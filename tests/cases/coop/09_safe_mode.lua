local H = dofile("tests/helpers.lua")

DebugPrint = function(args) end
local SafeMode = H.load("game/scripts/SafeMode.lua")

local config = {
    SafeMode = true,
    EnemyScaling = { Enabled = true },
    EnemyScalingPresets = { Enabled = true },
    ReviveTimer = { Enabled = true },
    ReviveOnClear = { Enabled = true },
    SharedHealthPool = { Enabled = true },
    KeepsakeSelection = { Enabled = true },
}

SafeMode.Apply(config)

assert(config.EnemyScaling.Enabled == false, "safe mode disables enemy scaling")
assert(config.EnemyScalingPresets.Enabled == false, "safe mode disables presets")
assert(config.ReviveTimer.Enabled == false, "safe mode disables revive timer")
assert(config.ReviveOnClear.Enabled == false, "safe mode disables revive on clear")
assert(config.SharedHealthPool.Enabled == false, "safe mode disables shared health")
assert(config.KeepsakeSelection.Enabled == false, "safe mode disables keepsake")

-- core handling untouched: SafeMode does not remove keys
assert(config.SafeMode == true, "safe mode flag stays")

-- inactive: does nothing
local config2 = { SafeMode = false, ReviveTimer = { Enabled = true } }
SafeMode.Apply(config2)
assert(config2.ReviveTimer.Enabled == true, "inactive safe mode leaves features")

-- IsActive
assert(SafeMode.IsActive(config) == true, "IsActive true")
assert(SafeMode.IsActive(config2) == false, "IsActive false")

print("PASS safe mode")