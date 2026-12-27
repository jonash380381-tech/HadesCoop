-- UIHooks.UpdateSuperUIComponent wrapper:
-- explicit main context runs only the main function;
-- explicit second context runs only SecondPlayerUi.UpdateSuperUIComponent;
-- with no explicit context it schedules both heroes in their own context.
local H = dofile("tests/helpers.lua")

local mainHero = { ObjectId = 40000 }
local secondHero = { ObjectId = 39999 }
local heroCtx = { explicit = false, current = mainHero, scheduled = {} }
local origCalls, secondCalls = {}, {}

local secondUiStub = {
    ScreenAnchors = { SuperPipBackingIds = { 11 } },
    UpdateSuperUIComponent = function(...) secondCalls[#secondCalls + 1] = { ... } end,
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
        RunWithHeroContext = function(hero, fn, ...)
            heroCtx.scheduled[#heroCtx.scheduled + 1] = { hero = hero, fn = fn, args = { ... } }
        end,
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
    "PinTraitDetails", "PulseText",
}) do _G[name] = dummy end
UpdateSuperUIComponent = function(...) origCalls[#origCalls + 1] = { ... } end
ScreenAnchors = { SuperPipBackingIds = { 11 } }

local UIHooks = H.load("game/scripts/hooks/UIHooks.lua")
UIHooks.InitHooks()

-- Explicit player 1 context: only the main component runs.
heroCtx.explicit, heroCtx.current = true, mainHero
origCalls, secondCalls, heroCtx.scheduled = {}, {}, {}
UpdateSuperUIComponent(1, 0.25)
assert(#origCalls == 1 and origCalls[1][1] == 1 and origCalls[1][2] == 0.25, "P1 explicit: main must run once")
assert(#secondCalls == 0, "P1 explicit: P2 component must not run")
assert(#heroCtx.scheduled == 0, "P1 explicit: no scheduling expected")

-- Explicit player 2 context: only SecondPlayerUi.UpdateSuperUIComponent runs.
heroCtx.explicit, heroCtx.current = true, secondHero
origCalls, secondCalls, heroCtx.scheduled = {}, {}, {}
UpdateSuperUIComponent(2, 0.75)
assert(#origCalls == 0, "P2 explicit: main must not run")
assert(#secondCalls == 1 and secondCalls[1][1] == 2 and secondCalls[1][2] == 0.75, "P2 explicit: P2 component must run once")
assert(#heroCtx.scheduled == 0, "P2 explicit: no scheduling expected")

-- No explicit context: both heroes are scheduled with their own function.
heroCtx.explicit = false
origCalls, secondCalls, heroCtx.scheduled = {}, {}, {}
UpdateSuperUIComponent(1, 0.5)
assert(#heroCtx.scheduled == 2, "no context: expected 2 scheduled updates, got " .. #heroCtx.scheduled)
local first, second = heroCtx.scheduled[1], heroCtx.scheduled[2]
assert(first.hero == mainHero and first.args[1] == 1 and first.args[2] == 0.5, "scheduled main update")
assert(second.hero == secondHero and second.args[1] == 1 and second.args[2] == 0.5, "scheduled second update")
first.fn(1, 0.5)
assert(#origCalls == 1, "scheduled main function must call the original")
second.fn(1, 0.5)
assert(#secondCalls == 1, "scheduled second function must call SecondPlayerUi.UpdateSuperUIComponent")

print("PASS 03_super_ui_component_context")
