-- UIHooks.AddLastStand: the CreateScreenObstacle and ScreenAnchors.LifePipIds
-- swap for player 2 is active only during the call and is restored on error.
local H = dofile("tests/helpers.lua")

local mainHero = { ObjectId = 40000 }
local secondHero = { ObjectId = 39999 }
local heroCtx = { explicit = false, current = mainHero }
local origObstacle = function() return "orig-obstacle" end
CreateScreenObstacle = origObstacle
ScreenWidth = 1920
local origPips = { 1, 2 }
ScreenAnchors = { SuperPipBackingIds = { 11 }, LifePipIds = origPips }
local secondPips = { 3, 4 }

local secondUiStub = {
    ScreenAnchors = { SuperPipBackingIds = { 11 }, LifePipIds = secondPips },
    UpdateSuperUIComponent = function() end,
}
local stubModules = {
    ["../SecondPlayerUI.lua"] = secondUiStub,
    ["../CombinedTraitsUI.lua"] = { ChangeHeroInTraitsMenu = function() end, GetCurrentTraitHero = function() return mainHero end },
    ["../CoopPlayers.lua"] = {
        GetMainHero = function() return mainHero end,
        GetHero = function(id) return id == 2 and secondHero or nil end,
        GetPlayersCount = function() return 2 end,
        GetPlayerByHero = function() return 1 end,
        PlayersIterator = function() return function() return nil end end,
    },
    ["../HookUtils.lua"] = {
        wrap = function(name, handler)
            local original = _G[name]
            _G[name] = function(...) return handler(original, ...) end
        end,
        onPreFunction = function() end,
        onPostFunction = function() end,
        replace = function(name, handler) _G[name] = handler end,
    },
    ["../HeroContext.lua"] = {
        IsHeroContextExplicit = function() return heroCtx.explicit end,
        GetCurrentHeroContext = function() return heroCtx.current end,
        GetDefaultHero = function() return heroCtx.current end,
        RunWithHeroContext = function(hero, fn, ...) return fn(...) end,
    },
    ["../RunEx.lua"] = { IsRunEnded = function() return false end },
}
ModRequire = function(path)
    return stubModules[path] or {}
end

local dummy = function() end
for _, name in ipairs({
    "ShowHealthUI", "UpdateHealthUI", "RecreateLifePips", "UpdateLifePips",
    "ShowAmmoUI", "StartAmmoReloadPresentation", "EndAmmoReloadPresentation", "UpdateAmmoUI",
    "AddAmmoPresentation", "ShowGunUI", "HideGunUI", "UpdateGunUI", "ShowSuperMeter",
    "UpdateSuperMeterUIReal", "DestroySuperMeter", "HideSuperMeter", "CloseAdvancedTooltipScreen",
    "PinTraitDetails", "PulseText", "UpdateSuperUIComponent",
}) do _G[name] = dummy end

local mode = "ok"
local origCalls = {}
local obstacleDuringCall, pipsDuringCall, transformedX
AddLastStand = function(args)
    obstacleDuringCall = CreateScreenObstacle
    pipsDuringCall = ScreenAnchors.LifePipIds
    origCalls[#origCalls + 1] = args
    if mode == "error" then
        error("boom-last-stand", 0)
    end
    local probe = { X = 100 }
    CreateScreenObstacle(probe)
    transformedX = probe.X
    return "ok"
end

local UIHooks = H.load("game/scripts/hooks/UIHooks.lua")
UIHooks.InitHooks()
assert(type(AddLastStand) == "function", "AddLastStand must be wrapped")

local function resetRecords()
    origCalls, transformedX = {}, nil
    obstacleDuringCall, pipsDuringCall = nil, nil
end

-- Main hero, normal call: no swap.
heroCtx.current = mainHero
resetRecords()
local args1 = { Id = 1 }
AddLastStand(args1)
assert(#origCalls == 1 and origCalls[1] == args1, "main: base called once with same args")
assert(obstacleDuringCall == origObstacle, "main: obstacle must not be swapped")
assert(pipsDuringCall == origPips, "main: pips must not be swapped")
assert(transformedX == 100, "main: obstacle X must not change")
assert(CreateScreenObstacle == origObstacle and ScreenAnchors.LifePipIds == origPips, "main: globals unchanged")

-- Second hero, normal call: swap active during call, restored after.
heroCtx.current = secondHero
resetRecords()
local args2 = { Id = 2 }
AddLastStand(args2)
assert(#origCalls == 1 and origCalls[1] == args2, "second normal: base called once")
assert(obstacleDuringCall ~= origObstacle and type(obstacleDuringCall) == "function", "second normal: obstacle swapped during call")
assert(pipsDuringCall == secondPips, "second normal: second pips active during call")
assert(transformedX == 1810, "second normal: X mirrored, got " .. tostring(transformedX))
assert(CreateScreenObstacle == origObstacle, "second normal: obstacle restored")
assert(ScreenAnchors.LifePipIds == origPips, "second normal: pips restored")
assert(secondUiStub.ScreenAnchors.LifePipIds == secondPips, "second normal: second pips untouched")

-- Second hero, base raises: both globals restored and error message kept.
heroCtx.current = secondHero
mode = "error"
resetRecords()
local ok, err = pcall(AddLastStand, { Id = 3 })
mode = "ok"
assert(ok == false, "second error: error must propagate")
assert(tostring(err):find("boom-last-stand", 1, true), "second error: message must be kept, got " .. tostring(err))
assert(pipsDuringCall == secondPips, "second error: swap was active before the error")
assert(CreateScreenObstacle == origObstacle, "second error: obstacle must be restored")
assert(ScreenAnchors.LifePipIds == origPips, "second error: pips must be restored")

-- Main hero, base raises: error propagates, globals unchanged.
heroCtx.current = mainHero
local mainPips = { 5, 6 }
ScreenAnchors.LifePipIds = mainPips
mode = "error"
resetRecords()
ok, err = pcall(AddLastStand, { Id = 4 })
mode = "ok"
assert(ok == false and tostring(err):find("boom-last-stand", 1, true), "main error: error must propagate")
assert(CreateScreenObstacle == origObstacle and ScreenAnchors.LifePipIds == mainPips, "main error: globals unchanged")

-- Second hero with nil backup pips, error: nil restored.
heroCtx.current = secondHero
ScreenAnchors.LifePipIds = nil
mode = "error"
resetRecords()
ok, err = pcall(AddLastStand, { Id = 5 })
mode = "ok"
assert(ok == false, "nil backup error: error must propagate")
assert(CreateScreenObstacle == origObstacle, "nil backup error: obstacle restored")
assert(ScreenAnchors.LifePipIds == nil, "nil backup error: nil pips restored")

-- Second hero with nil backup pips, normal call: nil restored.
resetRecords()
ok, err = pcall(AddLastStand, { Id = 6 })
assert(ok == true, "nil backup normal: call must succeed, got " .. tostring(err))
assert(CreateScreenObstacle == origObstacle, "nil backup normal: obstacle restored")
assert(ScreenAnchors.LifePipIds == nil, "nil backup normal: nil pips restored")
assert(transformedX == 1810, "nil backup normal: X mirrored")

print("PASS 05_add_last_stand_restore")
