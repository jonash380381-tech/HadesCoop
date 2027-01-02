local H = dofile("tests/helpers.lua")

local ConfigStore = H.load("game/scripts/ConfigStore.lua")

assert(type(ConfigStore.DefaultPath()) == "string", "default path is a string")
assert(ConfigStore.DefaultPath():find("CoopUserConfig.txt", 1, true) ~= nil, "default path has file name")

local path = os.tmpname()
os.remove(path)

-- missing file: load returns nil, save to bad path fails
assert(ConfigStore.Load(path) == nil, "missing file returns nil")
assert(ConfigStore.Save({}, "") == false, "empty path save fails")

-- save writes known keys
local config = {
    SafeMode = true,
    TextAbovePlayersEnabled = true,
    Player1HasOutline = false,
    Player2HasOutline = true,
    EnemyScaling = { Enabled = true, EnemyHealthMultiplier = 1.5, EnemyDamageMultiplier = 1.25 },
    EnemyScalingPresets = { Enabled = true, Preset = "Hard" },
    ReviveTimer = { Enabled = true, Seconds = 8 },
    SharedHealthPool = { Enabled = true },
    KeepsakeSelection = { Enabled = true, Player2Keepsake = "HermesKeepsake" },
    AspectSelection = { Enabled = true, Player2Weapon = "BowWeapon", Player2Aspect = 3 },
    ReviveOnClear = { Enabled = true, HealthShare = 75 },
}
assert(ConfigStore.Save(config, path) == true, "save succeeds")

-- load returns typed values
local loaded = ConfigStore.Load(path)
assert(type(loaded) == "table", "load returns a table")
assert(loaded.SafeMode == true, "bool true loads")
assert(loaded.Player1HasOutline == false, "bool false loads")
assert(loaded["EnemyScaling.EnemyHealthMultiplier"] == 1.5, "number loads")
assert(loaded["EnemyScalingPresets.Preset"] == "Hard", "string loads")
assert(loaded["KeepsakeSelection.Player2Keepsake"] == "HermesKeepsake", "keepsake loads")
assert(loaded["AspectSelection.Player2Weapon"] == "BowWeapon", "weapon loads")
assert(loaded["AspectSelection.Player2Aspect"] == 3, "aspect loads")
assert(loaded["ReviveOnClear.HealthShare"] == 75, "health share loads")

-- apply into a fresh config creates missing sections
local target = {}
local count = ConfigStore.Apply(target, loaded)
assert(count > 0, "apply sets values")
assert(target.SafeMode == true, "safe mode applied")
assert(target.EnemyScaling.Enabled == true, "nested bool applied")
assert(target.EnemyScaling.EnemyHealthMultiplier == 1.5, "nested number applied")
assert(target.AspectSelection.Player2Weapon == "BowWeapon", "nested string applied")
assert(target.ReviveOnClear.HealthShare == 75, "nested revive share applied")

-- bad types are ignored
local badCount = ConfigStore.Apply(target, { SafeMode = "yes", ["EnemyScaling.EnemyHealthMultiplier"] = "bad", ["AspectSelection.Player2Aspect"] = "bad" })
assert(target.SafeMode == true, "bad bool leaves old value")
assert(target.EnemyScaling.EnemyHealthMultiplier == 1.5, "bad number leaves old value")
assert(badCount == 0, "bad values are not applied")

-- bad lines in file are skipped
local f = assert(io.open(path, "w"))
f:write("SafeMode=notabool\nUnknownKey=1\nReviveTimer.Seconds=abc\nReviveTimer.Enabled=true\n")
f:close()
local partial = ConfigStore.Load(path)
assert(partial.SafeMode == nil, "bad bool skipped")
assert(partial.UnknownKey == nil, "unknown key skipped")
assert(partial["ReviveTimer.Seconds"] == nil, "bad number skipped")
assert(partial["ReviveTimer.Enabled"] == true, "good line still loads")

-- save skips keys with wrong type
local badConfig = { SafeMode = "yes", Player1HasOutline = true }
local path2 = os.tmpname()
os.remove(path2)
assert(ConfigStore.Save(badConfig, path2) == true, "save with one bad value succeeds")
local loaded2 = ConfigStore.Load(path2)
assert(loaded2.SafeMode == nil, "bad value not saved")
assert(loaded2.Player1HasOutline == true, "good value saved")

os.remove(path)
os.remove(path2)
print("PASS config store")