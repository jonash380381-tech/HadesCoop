local H = dofile("tests/helpers.lua")

-- CoopPlayers setup
local debugMessages = {}
DebugPrint = function(args) debugMessages[#debugMessages+1] = args and args.Text end
GetDisplayName = function(args) return args and tostring(args.Text) or "" end
CoopGetPlayersCount = function() return 2 end
CoopHasPlayer = function() return true end
CoopCreatePlayer = function() return 2 end
CoopCreatePlayerUnit = function() return 9001 end
CoopControl = { InitControlSchemas = function() end, ResetAllPlayers = function() end }
GameState = { LastAwardTrait = nil, LastAssistTrait = nil }
WeaponSets = { HeroMeleeWeapons = { "WeaponSword" } }
local lastCreateArgs
HeroEx = { CreateFreshHero = function(args) lastCreateArgs = args; return { ObjectId = 999, Fresh = true, IsDead = false } end, GetGiftAndAssist = function() return nil, nil end, GetHeroWeaponFull = function() return nil, nil end }
RunEx = { WasTheFirstRunStarted = function() return false end, IsRunEnded = function() return false end }
GameModifed = { SetupAdditional = function() end }
HeroContext = { SetDefaultHero = function() end, RunWithHeroContext = function(h, fn, ...) return fn(...) end }
PlayerVisibilityHelper = { Markers = {}, AddPlayerMarkers = function() end, DestroyTextLabel = function() end }
MergeTables = function(a,b) local r={} for k,v in pairs(a or {}) do r[k]=v end for k,v in pairs(b or {}) do r[k]=v end return r end
CreateTextBox=function() return true end
AddOutline=function() end
SetUntargetable=function() end
SetUnitProperty=function() end

Config = { KeepsakeSelection = { Enabled = false, Player2Keepsake = "" }, AspectSelection = { Enabled = false, Player2Weapon = "", Player2Aspect = 1 } }
local modules = {
    ["GameModifed.lua"] = GameModifed, ["HeroContext.lua"] = HeroContext, ["CoopControl.lua"] = CoopControl,
    ["HeroEx.lua"] = HeroEx, ["RunEx.lua"] = RunEx, ["PlayerVisibilityHelper.lua"] = PlayerVisibilityHelper,
    ["config.lua"] = Config,
    ["KeepsakeSelection.lua"] = (function() local ok,m=pcall(H.load,"game/scripts/KeepsakeSelection.lua") return ok and m or nil end)(),
    ["AspectSelection.lua"] = (function() local ok,m=pcall(H.load,"game/scripts/AspectSelection.lua") return ok and m or nil end)(),
    ["TwoPlayerLog.lua"] = { Log = function() end },
}
ModRequire = function(path) local m=modules[path] if not m then error("unexpected: "..tostring(path)) end return m end

local CoopPlayers = H.load("game/scripts/CoopPlayers.lua")
local KS = H.load("game/scripts/KeepsakeSelection.lua")
local SHP = H.load("game/scripts/SharedHealthPool.lua")
local RT = H.load("game/scripts/ReviveTimer.lua")

-- player 1 only
CoopPlayers.CoopHeroes = {}
CoopPlayers.CoopHeroes[1] = { IsDead = false, Health = 50, MaxHealth = 50 }
assert(CoopPlayers.GetHero(1) ~= nil, "p1 hero exists")
assert(CoopPlayers.GetHero(2) == nil, "p2 absent")

-- player 2 only (late joiner)
CoopPlayers.CoopHeroes[2] = { IsDead = false, Health = 50, MaxHealth = 50, Fresh = true }
assert(CoopPlayers.GetHero(2).Fresh == true, "p2 fresh")

-- both at once
assert(CoopPlayers.HasAlivePlayers() == true, "both alive")
CoopPlayers.CoopHeroes[2].IsDead = true
assert(CoopPlayers.HasAlivePlayers() == true, "p1 still alive")
CoopPlayers.CoopHeroes[1].IsDead = true
assert(CoopPlayers.HasAlivePlayers() == false, "both dead")

-- dead player revive timer
local t = RT.New()
RT.Start(t, 0, 2)
assert(RT.ShouldRevive(t, 1) == false, "not yet")
assert(RT.ShouldRevive(t, 2) == true, "revive ready")

-- shared health pool damage
assert(SHP.ApplyDamage(100, 30) == 70, "pool damage")

-- keepsake late joiner
local cfg = KS.ClampConfig({ Enabled = true, Player2Keepsake = "HermesKeepsake" })
assert(KS.GetKeepsake(cfg, 2) == "HermesKeepsake", "late joiner keepsake")
assert(KS.GetKeepsake(cfg, 1) == nil, "p1 keeps default")

-- aspect selection wiring: player 2 fresh hero gets chosen weapon and aspect
Config.AspectSelection = { Enabled = true, Player2Weapon = "WeaponSword", Player2Aspect = 3 }
CoopPlayers.CoopHeroes = {}
CurrentRun = {}
lastCreateArgs = nil
assert(CoopPlayers.InitCoopUnit(2) ~= false, "init unit with aspect enabled")
assert(lastCreateArgs ~= nil, "fresh hero created")
assert(lastCreateArgs.weaponName == "WeaponSword", "chosen weapon passed")
assert(lastCreateArgs.weaponVariant == 3, "chosen aspect passed")

-- keepsake selection wiring uses the KeepsakeSelection sub-config
Config.KeepsakeSelection = { Enabled = true, Player2Keepsake = "HermesKeepsake" }
CoopPlayers.CoopHeroes = {}
CurrentRun = {}
lastCreateArgs = nil
assert(CoopPlayers.InitCoopUnit(2) ~= false, "init unit with keepsake enabled")
assert(lastCreateArgs.keepsake == "HermesKeepsake", "chosen keepsake passed")

print("PASS two-player choices")