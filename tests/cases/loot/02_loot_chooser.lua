-- LootRoomDuplicated chooser rotation and late joiner.
local H = dofile("tests/helpers.lua")

local debugMessages = {}
DebugPrint = function(args) debugMessages[#debugMessages + 1] = args and args.Text end
GetDisplayName = function(args) return args and tostring(args.Text) or "" end

local player1 = { ObjectId = 40001, IsDead = false }
local player2 = { ObjectId = 40002, IsDead = false }
local aliveHeroes = { player1, player2 }

local hidden = {}
local teleported = {}
local invCalls = {}
local vulnCalls = {}

local CoopPlayers = {
    GetPlayersCount = function() return 2 end,
    GetHero = function(id) if id == 1 then return player1 elseif id == 2 then return player2 end end,
    GetPlayerByHero = function(h) if h == player1 then return 1 elseif h == player2 then return 2 end end,
    GetAliveHeroes = function() return aliveHeroes end,
    PlayersIterator = function()
        local i = 0
        return function()
            i = i + 1
            if aliveHeroes[i] then return i, aliveHeroes[i] end
        end
    end,
    AdditionalHeroesIterator = function()
        local t = { [2] = player2 }
        local i = 1
        return function() i = i + 1; if t[i] then return i, t[i] end end, t, 1
    end,
}
local HeroContext = {
    RunWithHeroContext = function(h, fn, ...) return fn(...) end,
    RunWithHeroContextAwait = function(h, fn, ...) return fn(...) end,
}
local HeroEx = { HideHero = function(h) hidden[#hidden + 1] = h end }
local CoopCamera = { SetHeroIgnored = function() end, ForceFocus = function() end, ResetIgnore = function() end }
local RunEx = {
    IsFinalBossDoor = function() return false end,
    IsDoorSpecial = function() return false end,
    IsStyxTempleHubRoom = function() return false end,
}
local TableUtils = {
    last = function(t) return t[#t] end,
    after = function(t, v) if v == t[1] then return t[2] end return t[1] end,
}
local GameFlags = { LeaveRoomHandlesOnce = false }
local CoopControl = {}
local SetPlayerInvulnerable = function(name) invCalls[#invCalls + 1] = name end
local SetPlayerVulnerable = function(name) vulnCalls[#vulnCalls + 1] = name end

local modules = {}
ModRequire = function(path)
    local m = modules[path]
    if not m then error("unexpected ModRequire: " .. tostring(path)) end
    return m
end
modules["../HeroContext.lua"] = HeroContext
modules["../CoopPlayers.lua"] = CoopPlayers
modules["../HeroContextProxyStore.lua"] = { GetOrCreate = function() return { Reset = function() end } end }
modules["../TableUtils.lua"] = TableUtils
modules["../HeroEx.lua"] = HeroEx
modules["../RunEx.lua"] = RunEx
modules["../CoopCamera.lua"] = CoopCamera
modules["../GameFlags.lua"] = GameFlags
modules["config.lua"] = { RoomDuplicatedDelivery = { DuplicateChaosBoon = true }, LootDelivery = "RoomDuplicated" }
modules["../config.lua"] = modules["config.lua"]
modules["../HookUtils.lua"] = H.load("game/scripts/HookUtils.lua")

_G.SetPlayerInvulnerable = SetPlayerInvulnerable
_G.SetPlayerVulnerable = SetPlayerVulnerable
_G.Teleport = function(args) teleported[#teleported + 1] = args end
_G.AddInputBlock = function() end
_G.RemoveInputBlock = function() end
_G.SetAlpha = function() end
_G.CreateScreenObstacle = function() return 1 end
_G.SetAnimation = function() end
_G.Destroy = function() end
_G.CombineTables = function(a, b) local r = {} for k, v in pairs(a or {}) do r[k] = v end for k, v in pairs(b or {}) do r[k] = v end return r end
_G.MergeTables = _G.CombineTables
_G.IsEmpty = function(t) return t == nil or next(t) == nil end
OfferedExitDoors = {}

local LootRoomDuplicated = H.load("game/scripts/loot/LootRoomDuplicated.lua")

-- late joiner sees current chooser: IsSpecialDoorAllowed
LootRoomDuplicated.CurrentHeroChooser = player1
assert(LootRoomDuplicated.IsSpecialDoorAllowed() == true, "late joiner allowed when chooser is first alive")

-- player1 picks: door usable
CurrentRun = { Hero = player1, CurrentRoom = { ChosenRewardType = "Boon", ForceLootName = "A" }, StyxLoot = nil, StyxChoosenDoor = nil }
LootRoomDuplicated.CurrentHeroChooser = player1
LootRoomDuplicated.RewardChoiseInProgress = false
local door = { Room = CurrentRun.CurrentRoom, ObjectId = 100, ReadyToUse = true }
local baseCalls = 0
LootRoomDuplicated.LeaveRoomWrap(function() baseCalls = baseCalls + 1 end, CurrentRun, door)
assert(LootRoomDuplicated.CurrentHeroChooser == player2, "chooser must move to player 2 after player 1 picks")
assert(GameFlags.LeaveRoomHandlesOnce == false, "not finished after first pick")

-- player2 picks (last chooser): finishes
hidden = {}
teleported = {}
GameFlags.LeaveRoomHandlesOnce = false
LootRoomDuplicated.RewardChoiseInProgress = true
LootRoomDuplicated.ChosenPlayerLoot = {}
LootRoomDuplicated.CurrentHeroChooser = player2
CurrentRun.Hero = player2
CurrentRun.CurrentRoom = { ChosenRewardType = "Boon", ForceLootName = "B" }
door = { Room = CurrentRun.CurrentRoom, ObjectId = 101, ReadyToUse = true }
LootRoomDuplicated.LeaveRoomWrap(function() baseCalls = baseCalls + 1 end, CurrentRun, door)
assert(LootRoomDuplicated.CurrentHeroChooser == nil, "chooser must clear after last pick")
assert(LootRoomDuplicated.RewardChoiseInProgress == false, "choice loop must end")
assert(#vulnCalls >= 1, "SetPlayerVulnerable must be called on finish")

-- late joiner mid-choice sees current chooser
LootRoomDuplicated.CurrentHeroChooser = player2
assert(LootRoomDuplicated.IsSpecialDoorAllowed() == false, "late joiner not allowed when chooser is player 2")

print("PASS loot chooser")