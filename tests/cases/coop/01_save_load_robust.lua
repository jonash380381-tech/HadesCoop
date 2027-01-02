local H = dofile("tests/helpers.lua")

local debugMessages = {}
DebugPrint = function(args) debugMessages[#debugMessages + 1] = args and args.Text end
GetDisplayName = function(args) return args and tostring(args.Text) or "" end

-- game globals
CoopGetPlayersCount = function() return 2 end
CoopHasPlayer = function() return true end
CoopCreatePlayer = function() return 2 end
CoopCreatePlayerUnit = function() return 9001 end
CoopControl = { InitControlSchemas = function() end, ResetAllPlayers = function() end }
GameState = { LastAwardTrait = nil, LastAssistTrait = nil }
WeaponSets = { HeroMeleeWeapons = { "WeaponSword" } }
HeroEx = { CreateFreshHero = function() return { ObjectId = 999, Fresh = true } end, GetGiftAndAssist = function() return nil, nil end, GetHeroWeaponFull = function() return nil, nil end }
RunEx = { WasTheFirstRunStarted = function() return false end, IsRunEnded = function() return false end, IsShopRoomName = function() return false end, IsStoryRoomName = function() return false end, IsPrebossRoomName = function() return false end }
GameModifed = { SetupAdditional = function() end }
HeroContext = { SetDefaultHero = function() end, RunWithHeroContext = function(h, fn, ...) return fn(...) end, GetCurrentHeroContext = function() return nil end }
PlayerVisibilityHelper = { Markers = {}, AddPlayerMarkers = function() end, DestroyTextLabel = function() end }
MergeTables = function(a, b) local r = {} for k, v in pairs(a or {}) do r[k] = v end for k, v in pairs(b or {}) do r[k] = v end return r end
CreateTextBox = function() return true end
AddOutline = function() end
SetUntargetable = function() end
SetUnitProperty = function() end

Config = { KeepsakeSelection = { Enabled = false, Player2Keepsake = "" }, AspectSelection = { Enabled = false, Player2Weapon = "", Player2Aspect = 1 } }
local modules = {
    ["GameModifed.lua"] = GameModifed,
    ["config.lua"] = Config,
    ["KeepsakeSelection.lua"] = (function() local ok,m=pcall(H.load,"game/scripts/KeepsakeSelection.lua") return ok and m or nil end)(),
    ["AspectSelection.lua"] = (function() local ok,m=pcall(H.load,"game/scripts/AspectSelection.lua") return ok and m or nil end)(),
    ["TwoPlayerLog.lua"] = { Log = function() end },
    ["HeroContext.lua"] = HeroContext,
    ["CoopControl.lua"] = CoopControl,
    ["HeroEx.lua"] = HeroEx,
    ["RunEx.lua"] = RunEx,
    ["PlayerVisibilityHelper.lua"] = PlayerVisibilityHelper,
}
ModRequire = function(path)
    local m = modules[path]
    if not m then error("unexpected ModRequire: " .. tostring(path)) end
    return m
end

local CoopPlayers = H.load("game/scripts/CoopPlayers.lua")

local function reset()
    CoopPlayers.CoopHeroes = {}
    CoopPlayers.PlayerUnitIdToHero = {}
    debugMessages = {}
    CurrentRun = { CurrentRoom = { Name = "Room" } }
end

-- 1. RestoreSavedHero: missing saved hero -> no crash, no hero.
reset()
CoopPlayers.RestoreSavedHero(2)
assert(CoopPlayers.CoopHeroes[2] == nil, "missing saved hero leaves slot nil")

-- 2. RestoreSavedHero: wrong type (number) -> no crash.
reset()
CurrentRun["Hero2"] = 42
CoopPlayers.RestoreSavedHero(2)
assert(CoopPlayers.CoopHeroes[2] == nil, "wrong-type saved hero leaves slot nil")

-- 3. RestoreSavedHero: valid dead hero -> stored, no InitCoopUnit.
reset()
local deadHero = { ObjectId = 500, IsDead = true, Health = 0 }
CurrentRun["Hero2"] = deadHero
CoopPlayers.RestoreSavedHero(2)
assert(CoopPlayers.CoopHeroes[2] == deadHero, "valid dead hero stored")

-- 4. RestoreSavedHero: newer save version -> skip, log, keep nil.
reset()
CurrentRun["Hero2"] = { ObjectId = 500, IsDead = true }
CurrentRun.CoopSaveVersion = 999
CoopPlayers.RestoreSavedHero(2)
assert(CoopPlayers.CoopHeroes[2] == nil, "newer version skips load")
local found = false
for _, m in ipairs(debugMessages) do if tostring(m):find("newer version", 1, true) then found = true end end
assert(found, "newer version logged")

-- 5. CoopInit: missing/wrong-type saved heroes skipped, no crash.
reset()
CurrentRun["Hero2"] = "bad"
CurrentRun.CoopSaveVersion = 1
CoopPlayers.CoopInit()
assert(CoopPlayers.CoopHeroes[2] == nil, "invalid saved hero skipped in CoopInit")

-- 6. CoopInit: newer version skips all coop load.
reset()
CurrentRun["Hero2"] = { ObjectId = 700, IsDead = true }
CurrentRun.CoopSaveVersion = 999
CoopPlayers.CoopInit()
assert(CoopPlayers.CoopHeroes[2] == nil, "newer version skips all in CoopInit")

-- 7. Player leave mid-run removes state.
reset()
CoopPlayers.CoopHeroes[2] = { ObjectId = 800, Buff = "old" }
CoopPlayers.PlayerUnitIdToHero[800] = CoopPlayers.CoopHeroes[2]
CurrentRun["Hero2"] = CoopPlayers.CoopHeroes[2]
CoopPlayers.RemovePlayer(2)
assert(CoopPlayers.CoopHeroes[2] == nil, "hero slot cleared")
assert(CoopPlayers.PlayerUnitIdToHero[800] == nil, "unit map cleared")
assert(CurrentRun["Hero2"] == nil, "saved hero cleared")

-- 8. Rejoin starts clean: InitCoopUnit creates a fresh hero, no leftover buffs.
reset()
CoopPlayers.RemovePlayer(2)
local hero = CoopPlayers.InitCoopUnit(2)
assert(type(hero) == "table" and hero.Fresh == true, "rejoin creates fresh hero")
assert(CoopPlayers.CoopHeroes[2] == hero, "fresh hero stored")
assert(CoopPlayers.CoopHeroes[2].Buff == nil, "no leftover buff")

print("PASS save/load robustness")