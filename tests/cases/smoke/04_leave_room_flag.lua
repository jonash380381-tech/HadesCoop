-- LootRoomDuplicated.LeaveRoomWrap sets GameFlags.LeaveRoomHandlesOnce true
-- only when the choice loop finishes (last chooser, or P1 picks Shop/Story).
local H = dofile("tests/helpers.lua")

local TableUtils = H.load("game/scripts/TableUtils.lua")
local GameFlags = H.load("game/scripts/GameFlags.lua")
local Config = H.load("game/scripts/config.lua")

local hero1 = { ObjectId = 40000, IsDead = false, Traits = {} }
local hero2 = { ObjectId = 39999, IsDead = false, Traits = {} }
local alive = { hero1, hero2 }

local coopStub = {
    GetAliveHeroes = function() return alive end,
    GetPlayerByHero = function(h)
        if h == hero1 then return 1 elseif h == hero2 then return 2 end
    end,
    PlayersIterator = function() return function() return nil end end,
    AdditionalHeroesIterator = function() return function() return nil end end,
}
local runExStub = {
    IsDoorSpecial = function() return _G.testDoorSpecial == true end,
    IsFinalBossDoor = function() return _G.testFinalBoss == true end,
    IsStyxTempleHubRoom = function() return false end,
    IsShopRoomName = function() return false end,
    IsStoryRoomName = function() return false end,
    IsPrebossRoomName = function() return false end,
    IsRunEnded = function() return false end,
    RemoveDoorReward = function() end,
}
local modules = {
    ["../TableUtils.lua"] = TableUtils,
    ["../GameFlags.lua"] = GameFlags,
    ["../config.lua"] = Config,
    ["../CoopPlayers.lua"] = coopStub,
    ["../HeroContext.lua"] = {
        RunWithHeroContext = function() end,
        RunWithHeroContextAwait = function() end,
        RunWithHeroContextReturn = function() end,
    },
    ["../RunEx.lua"] = runExStub,
    ["../CoopCamera.lua"] = { SetHeroIgnored = function() end, ForceFocus = function() end, ResetIgnore = function() end },
    ["../HookUtils.lua"] = { wrap = function() end, onPreFunction = function() end, onPostFunction = function() end },
    ["../HeroContextProxyStore.lua"] = { Get = function() return nil end },
    ["../HeroEx.lua"] = { GetGiftAndAssist = function() return nil, nil end },
}
ModRequire = function(path)
    local m = modules[path]
    if not m then error("unexpected ModRequire: " .. tostring(path)) end
    return m
end

SetPlayerInvulnerable = function() end
SetPlayerVulnerable = function() end
AddInputBlock = function() end
RemoveInputBlock = function() end
OfferedExitDoors = {}
CheckDoorHealTrait = function() end

local LootRoomDuplicated = H.load("game/scripts/loot/LootRoomDuplicated.lua")

local function newDoor(rewardType)
    return {
        ObjectId = 7,
        Room = {
            ChosenRewardType = rewardType,
            ForceLootName = rewardType and ("Reward" .. rewardType) or nil,
        },
    }
end

local function resetState(hero, savedSkip, chooser)
    CurrentRun = { Hero = hero, CurrentRoom = { SkipLoadNextMap = savedSkip }, StyxLoot = nil }
    LootRoomDuplicated.ResetRoomLootState()
    LootRoomDuplicated.CurrentHeroChooser = chooser
    LootRoomDuplicated.RewardChoiseInProgress = false
    LootRoomDuplicated.ChosenPlayerLoot = {}
    GameFlags.LeaveRoomHandlesOnce = true
end

local function runExit(door)
    local record = {}
    local result = LootRoomDuplicated.LeaveRoomWrap(function(run, d)
        record.called = (record.called or 0) + 1
        record.flag = GameFlags.LeaveRoomHandlesOnce
        record.skip = CurrentRun.CurrentRoom.SkipLoadNextMap
        return "base-return"
    end, CurrentRun, door)
    return record, result
end

-- First pick of two alive heroes: loop not finished, flag false during baseFun.
resetState(hero1, false, hero1)
local record = runExit(newDoor("Boon"))
assert(record.called == 1, "first pick: baseFun must run once")
assert(record.flag == false, "first pick: LeaveRoomHandlesOnce must be false")
assert(record.skip == true, "first pick: SkipLoadNextMap must be true")
assert(LootRoomDuplicated.ChosenPlayerLoot[1].rewardType == "Boon", "first pick: choice saved")
assert(LootRoomDuplicated.CurrentHeroChooser == hero2, "first pick: chooser must advance to P2")
assert(LootRoomDuplicated.RewardChoiseInProgress == true, "first pick: loop in progress")

-- Last chooser in a normal room: real exit, flag true before baseFun.
resetState(hero2, false, hero2)
record = runExit(newDoor("Boon"))
assert(record.called == 1, "last pick: baseFun must run once")
assert(record.flag == true, "last pick: LeaveRoomHandlesOnce must be true")
assert(record.skip == false, "last pick: SkipLoadNextMap must be restored")
assert(LootRoomDuplicated.CurrentHeroChooser == nil, "last pick: chooser reset")
assert(LootRoomDuplicated.RewardChoiseInProgress == false, "last pick: loop finished")
assert(LootRoomDuplicated.ChosenPlayerLoot[2].rewardType == "Boon", "last pick: P2 choice saved")

-- P1 picks Shop or Story: loop ends even when P1 is not last in alive list.
for _, rewardType in ipairs({ "Shop", "Story" }) do
    resetState(hero1, true, hero1)
    record = runExit(newDoor(rewardType))
    assert(record.called == 1 and record.flag == true, rewardType .. ": flag must be true")
    assert(record.skip == true, rewardType .. ": saved SkipLoadNextMap must be restored")
    assert(LootRoomDuplicated.CurrentHeroChooser == nil, rewardType .. ": loop finished")
end

-- Special door and final boss door: flag true, saved skip restored, return passed through.
for _, kind in ipairs({ "special", "finalBoss" }) do
    resetState(hero1, true, hero1)
    CurrentRun.CurrentRoom.SkipLoadNextMap = false
    testDoorSpecial = (kind == "special")
    testFinalBoss = (kind == "finalBoss")
    record, result = runExit(newDoor("Boon"))
    testDoorSpecial, testFinalBoss = false, false
    assert(record.called == 1 and record.flag == true, kind .. ": flag must be true")
    assert(record.skip == true, kind .. ": saved SkipLoadNextMap must be restored")
    assert(result == "base-return", kind .. ": return value must pass through")
    assert(LootRoomDuplicated.ChosenPlayerLoot[1] == nil, kind .. ": no choice recorded")
end

-- No chooser: flag true, saved skip restored.
resetState(hero1, false, nil)
record, result = runExit(newDoor("Boon"))
assert(record.called == 1 and record.flag == true and record.skip == false, "no chooser: flag true and skip restored")

-- Only one living hero: that hero is the last chooser.
resetState(hero2, false, hero1)
local oneAlive = { hero1 }
coopStub.GetAliveHeroes = function() return oneAlive end
record = runExit(newDoor("Boon"))
coopStub.GetAliveHeroes = function() return alive end
assert(record.called == 1 and record.flag == true, "single living hero: loop must finish")

print("PASS 04_leave_room_flag")
