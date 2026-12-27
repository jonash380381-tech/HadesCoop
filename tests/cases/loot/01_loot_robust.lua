local H = dofile("tests/helpers.lua")

local debugMessages = {}
DebugPrint = function(args) debugMessages[#debugMessages + 1] = args and args.Text end
GetDisplayName = function(args) return args and tostring(args.Text) or "" end

-- stubs
HeroContext = { RunWithHeroContext = function(h, fn, ...) return fn(...) end, RunWithHeroContextAwait = function(h, fn, ...) return fn(...) end, RunWithHeroContextReturn = function(h, fn, ...) return fn(...) end }
CoopPlayers = {
    GetPlayersCount = function() return 2 end,
    GetHero = function(i) return { Id = i, IsDead = false } end,
    GetPlayerByHero = function(h) return h and h.Id or 1 end,
    GetAliveHeroes = function() return { { Id = 1, IsDead = false }, { Id = 2, IsDead = false } } end,
    PlayersIterator = function() return ipairs({ [1] = { Id = 1, IsDead = false }, [2] = { Id = 2, IsDead = false } }) end,
    AdditionalHeroesIterator = function() local t = { [1] = { Id = 1 }, [2] = { Id = 2 } }; return ipairs(t), t, 1 end,
}
HeroContextProxyStore = { GetOrCreate = function() return { Reset = function() end } end }
TableUtils = { last = function(t) return t[#t] end, after = function(t, v) return t[2] end }
HeroEx = { GetGiftAndAssist = function() return nil end, HideHero = function() end }
RunEx = { IsStyxTempleHubRoom = function() return false end, IsSecretRoom = function() return false end, IsDefaultDoorsLeadToRunProgress = function() return true end, IsFinalBossDoor = function() return false end, IsDoorSpecial = function() return false end, IsShopRoomName = function() return false end, IsStoryRoomName = function() return false end, IsPrebossRoomName = function() return false end, RemoveDoorReward = function() end, RemoveRewardFromAllDefaultDoors = function() end }
CoopCamera = { SetHeroIgnored = function() end, ForceFocus = function() end, ResetIgnore = function() end }
GameFlags = { LeaveRoomHandlesOnce = false }
Config = { RoomDuplicatedDelivery = { DuplicateChaosBoon = true }, LootDelivery = "RoomDuplicated" }
TraitData = {}
OfferedExitDoors = {}
CurrentRun = { CurrentRoom = { ChosenRewardType = "Boon", ForceLootName = "A" }, StyxLoot = nil }

local modules = {}
ModRequire = function(path)
    local m = modules[path]
    if not m then error("unexpected ModRequire: " .. tostring(path)) end
    return m
end
modules["../HeroContext.lua"] = HeroContext
modules["../CoopPlayers.lua"] = CoopPlayers
modules["../HeroContextProxyStore.lua"] = HeroContextProxyStore
modules["../TableUtils.lua"] = TableUtils
modules["../HeroEx.lua"] = HeroEx
modules["../RunEx.lua"] = RunEx
modules["../CoopCamera.lua"] = CoopCamera
modules["../GameFlags.lua"] = GameFlags
modules["../config.lua"] = Config
modules["config.lua"] = Config
modules["../HookUtils.lua"] = H.load("game/scripts/HookUtils.lua")
modules["LootQuery.lua"] = H.load("game/scripts/loot/LootQuery.lua")

local LootRoomDuplicated = H.load("game/scripts/loot/LootRoomDuplicated.lua")
local LootShared = H.load("game/scripts/loot/LootShared.lua")

-- 1. CreateRewardWrap tags loot when TagNextLootForPlayer set.
LootRoomDuplicated.TagNextLootForPlayer = 2
local baseCalled = 0
local loot1 = LootRoomDuplicated.CreateRewardWrap(function(...) baseCalled = baseCalled + 1; return { Name = "loot" } end, "arg")
assert(loot1.CoopChoosenPlayer == 2, "loot tagged for player 2")
assert(baseCalled == 1, "base called once")
assert(LootRoomDuplicated.TagNextLootForPlayer == nil, "tag cleared after use")

-- 2. Second pickup in same frame is not tagged (base runs, no tag).
local loot2 = LootRoomDuplicated.CreateRewardWrap(function(...) return { Name = "loot2" } end, "arg")
assert(loot2.CoopChoosenPlayer == nil, "second pickup not tagged")

-- 3. CanUseHeroLoot filters by tagged player.
local hero2 = { Id = 2 }
local hero1 = { Id = 1 }
assert(LootRoomDuplicated.CanUseHeroLoot({ CoopChoosenPlayer = 2 }, hero2) == true, "tagged player can use")
assert(LootRoomDuplicated.CanUseHeroLoot({ CoopChoosenPlayer = 2 }, hero1) == false, "other player cannot use")
assert(LootRoomDuplicated.CanUseHeroLoot({}, hero1) == true, "untagged loot usable by all")

-- 4. Missing/nil room reward: no throw, log line.
debugMessages = {}
CurrentRun.CurrentRoom = nil
local r = LootRoomDuplicated.SpawnRoomReward(function() return "base" end, {}, {})
assert(r == "base", "nil room returns base result")
local found = false
for _, m in ipairs(debugMessages) do if tostring(m):find("missing room reward", 1, true) then found = true end end
assert(found, "nil room logged")

-- 5. Missing reward table (nil reward type): no throw, log line.
debugMessages = {}
CurrentRun.CurrentRoom = { ChosenRewardType = nil, ChangeReward = nil }
local r2 = LootRoomDuplicated.SpawnRoomReward(function() return "base2" end, {}, {})
assert(r2 == "base2", "nil reward type returns base")
local found2 = false
for _, m in ipairs(debugMessages) do if tostring(m):find("missing reward table", 1, true) then found2 = true end end
assert(found2, "nil reward table logged")

-- 6. LootShared: SpawnRoomReward calls baseFun once for normal case.
debugMessages = {}
CurrentRun.CurrentRoom = { CoopModPlayerId = nil }
local baseCount = 0
LootShared.SpawnRoomReward(function() baseCount = baseCount + 1; return "shared" end, {}, {})
assert(baseCount == 1, "shared loot spawned once")

-- 7. LootShared: join-after (CoopModPlayerId nil) uses CurrentRun.Hero.
CurrentRun.Hero = { Id = 1, IsDead = false }
CurrentRun.CurrentRoom = { CoopModPlayerId = nil }
local usedHero = nil
HeroContext.RunWithHeroContextAwait = function(h, fn, ...) usedHero = h; return fn(...) end
LootShared.SpawnRoomReward(function() return "x" end, {}, {})
assert(usedHero == CurrentRun.Hero, "join-after uses current hero")

-- 8. LootShared: missing room -> no throw, log.
debugMessages = {}
CurrentRun.CurrentRoom = nil
local r3 = LootShared.SpawnRoomReward(function() return "base3" end, {}, {})
assert(r3 == "base3", "shared missing room returns base")

print("PASS loot robustness")