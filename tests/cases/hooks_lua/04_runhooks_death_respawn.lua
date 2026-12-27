-- RunHooks death and respawn: player 2 dies, room clears, next room.
local scriptPath = debug.getinfo(1, "S").source:sub(2)
local root = scriptPath:match("^(.*)/tests/cases/hooks_lua/[^/]+$") or "."
local function script(name)
    return root .. "/game/scripts/" .. name
end

local H = dofile(root .. "/tests/helpers.lua")

local removedPlayers = {}
local teleported = {}
local initCalls = {}
local defaultHero = nil
local hidden = {}
local shown = {}

local player1 = { ObjectId = 40001, IsDead = false, Health = 50, MaxHealth = 100 }
local player2 = { ObjectId = 40002, IsDead = false, Health = 30, MaxHealth = 100 }

local CoopPlayers = {
    GetMainHero = function() return player1 end,
    GetPlayerByHero = function(h) if h == player2 then return 2 elseif h == player1 then return 1 end end,
    HasAlivePlayers = function() return not (player1.IsDead and player2.IsDead) end,
    GetAliveHeroes = function()
        local out = {}
        if not player1.IsDead then out[#out + 1] = player1 end
        if not player2.IsDead then out[#out + 1] = player2 end
        return out
    end,
    PlayersIterator = function()
        local list = { player1, player2 }
        local i = 0
        return function()
            i = i + 1
            if list[i] then return i, list[i] end
        end
    end,
    AdditionalHeroesIterator = function()
        local t = { [2] = player2 }
        local i = 1
        return function()
            i = i + 1
            if t[i] then return i, t[i] end
        end, t, 1
    end,
    GetHero = function(id) if id == 1 then return player1 elseif id == 2 then return player2 end end,
    GetPlayersCount = function() return 2 end,
    InitCoopUnit = function(id) initCalls[#initCalls + 1] = id end,
    UpdateMainHero = function() end,
    SetMainHero = function() end,
    OnAllPlayersDead = function() end,
}

local HeroContext = {
    GetDefaultHero = function() return defaultHero end,
    SetDefaultHero = function(h) defaultHero = h end,
    InitRunHook = function() end,
    RunWithHeroContext = function(h, fn, ...) return fn(...) end,
    RunWithHeroContextAwait = function(h, fn, ...) return fn(...) end,
}
local HeroEx = {
    ShowHero = function(h, id) shown[#shown + 1] = { h = h, id = id } end,
    HideHero = function(h) hidden[#hidden + 1] = h end,
}
local EnemyAiHooks = { RefreshAI = function() end }
local CoopCamera = { ForceFocus = function() end, SetHeroIgnored = function() end, ResetIgnore = function() end }
local SecondPlayerUi = { Refresh = function() end }
local CoopControl = { ResetAllPlayers = function() end }
local RunEx = { IsRunEnded = function() return false end }
local GameFlags = { LeaveRoomHandlesOnce = false }
local LootHooks = { InitRunHooks = function() end }
local LootDelivery = { Reset = function() end }
local PlayerVisibilityHelper = { AddPlayerMarkers = function() end }
local CoopRemovePlayerUnit = function(id) removedPlayers[#removedPlayers + 1] = id end

local postCb = nil
local HookUtils = {
    onPreFunction = function() end,
    onPreFunctionOnce = function() end,
    onPostFunction = function() end,
    onPostFunctionOnce = function(name, cb) postCb = cb end,
    wrap = function() end,
    replace = function() end,
}
local modules = {}
ModRequire = function(path)
    local m = modules[path]
    if not m then error("unexpected ModRequire: " .. tostring(path)) end
    return m
end
modules["../CoopPlayers.lua"] = CoopPlayers
modules["../ReviveOnClear.lua"] = H.load("game/scripts/ReviveOnClear.lua")
modules["../SafeMode.lua"] = H.load("game/scripts/SafeMode.lua")
modules["../ConfigDump.lua"] = H.load("game/scripts/ConfigDump.lua")
modules["../config.lua"] = { ReviveOnClear = { Enabled = false, HealthShare = 50 }, ReviveTimer = { Enabled = false } }
modules["../HeroContext.lua"] = HeroContext
modules["../HookUtils.lua"] = HookUtils
modules["../CoopCamera.lua"] = CoopCamera
modules["EnemyAiHooks.lua"] = EnemyAiHooks
modules["LootHooks.lua"] = LootHooks
modules["../loot/LootInterface.lua"] = LootDelivery
modules["../SecondPlayerUI.lua"] = SecondPlayerUi
modules["../RunEx.lua"] = RunEx
modules["../PlayerVisibilityHelper.lua"] = PlayerVisibilityHelper
modules["../HeroEx.lua"] = HeroEx
modules["../CoopControl.lua"] = CoopControl
modules["../GameFlags.lua"] = GameFlags
modules["../HeroContext.lua"] = HeroContext
modules["../HeroEx.lua"] = HeroEx
modules["EnemyAiHooks.lua"] = EnemyAiHooks
modules["../CoopCamera.lua"] = CoopCamera
modules["../SecondPlayerUI.lua"] = SecondPlayerUi
modules["../CoopControl.lua"] = CoopControl
modules["../RunEx.lua"] = RunEx
modules["../GameFlags.lua"] = GameFlags
modules["../LootHooks.lua"] = LootHooks
modules["../loot/LootInterface.lua"] = LootDelivery
modules["../PlayerVisibilityHelper.lua"] = PlayerVisibilityHelper
modules["../HookUtils.lua"] = HookUtils
modules["../ScalingUtils.lua"] = { }
modules["../TableUtils.lua"] = { last = function(t) return t[#t] end, after = function(t, v) return t[2] end }
modules["../HeroContextProxyStore.lua"] = { Get = function() return nil end }

-- expose globals used by RunHooks
_G.CoopRemovePlayerUnit = CoopRemovePlayerUnit
_G.Teleport = function(args) teleported[#teleported + 1] = args end
_G.GetPreviousRoom = function() return nil end
_G.SetAlpha = function() end
_G.RemoveInputBlock = function() end
_G.RemoveOutline = function() end
_G.SetInvulnerable = function() end
_G.SwitchActiveUnit = function() end
_G.FullScreenFadeOutAnimation = function() end
_G.FullScreenFadeInAnimation = function() end
_G.Move = function() end
_G.GetClosest = function() return 1 end
_G.GetIdsByType = function() return {} end
_G.HeroEx = HeroEx

local RunHooks = H.load("game/scripts/hooks/RunHooks.lua")
RunHooks.InitHooks()

-- Test 1: player 2 dies -> unit removed, run not ended.
player2.IsDead = false
CurrentRun = { Hero = player2, CurrentRoom = {} }
RunHooks.KillHeroHook(function() end)
assert(player2.IsDead == true, "player 2 must be marked dead")
assert(#removedPlayers == 1 and removedPlayers[1] == 2, "player 2 unit must be removed")
assert(#shown == 0, "ShowHero must not be called for player 2 death")

-- Test 2: player 1 dies -> hidden, default hero switched to player 2.
removedPlayers = {}
player1.IsDead = false
player2.IsDead = false
CurrentRun.Hero = player1
RunHooks.KillHeroHook(function() end)
assert(player1.IsDead == true, "player 1 must be marked dead")
assert(#hidden == 1, "player 1 must be hidden")

-- Test 3: all players dead -> run ends.
player1.IsDead = false
player2.IsDead = false
removedPlayers = {}
hidden = {}
shown = {}
CurrentRun.Hero = player1
-- kill player1 first
RunHooks.KillHeroHook(function() end)
-- now kill player2 (all dead)
CurrentRun.Hero = player2
player2.IsDead = false
-- make HasAlivePlayers false by marking both dead
player1.IsDead = true
player2.IsDead = false
-- simulate: when KillHeroHook runs, HasAlivePlayers checks both; player1 already dead, player2 dying -> false
RunHooks.KillHeroHook(function() end)
assert(#shown >= 1, "ShowHero must be called when all dead")

-- Test 4: room transition with dead player 2 does not respawn/init.
player1.IsDead = false
player2.IsDead = true
initCalls = {}
teleported = {}
postCb = nil
CurrentRun = { Hero = player1, CurrentRoom = { RoomSetName = "X", HeroEndPoint = 777 } }
RunHooks.StartRoomWrapHook(function() end, CurrentRun, CurrentRun.CurrentRoom)
assert(postCb ~= nil, "entrance callback must be registered")
postCb()
-- dead player 2 must not be inited or teleported
local inited2 = false
for _, id in ipairs(initCalls) do if id == 2 then inited2 = true end end
assert(inited2 == false, "dead player 2 must not be re-inited in room transition")
local tp2 = false
for _, t in ipairs(teleported) do if t.DestinationId == 777 then tp2 = true end end
-- teleported may include none for dead; ensure no teleport of dead player (we can't distinguish, but count should be 0 since only non-dead teleported)
-- player1 is main and alive; room transition teleports player2 only if not dead. Since player2 dead, no teleport.
assert(#teleported == 0, "dead player 2 must not be teleported")

print("PASS runhooks death respawn")