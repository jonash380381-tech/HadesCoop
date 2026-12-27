local H = dofile("tests/helpers.lua")
local SP = H.load("game/scripts/ScalingPresets.lua")

-- normal case
assert(SP.IsValidPreset("Normal") == true, "Normal valid")
assert(SP.GetPreset("Normal").HealthMultiplier == 1.0, "Normal health")
assert(SP.GetPreset("Hard").DamageMultiplier == 1.5, "Hard damage")

-- cycle
assert(SP.CyclePreset("Easy") == "Normal", "cycle Easy")
assert(SP.CyclePreset("Hard") == "Easy", "cycle Hard wraps")

-- bad input
assert(SP.IsValidPreset("Foo") == false, "Foo invalid")
assert(SP.GetPreset("Foo").HealthMultiplier == 1.0, "bad preset falls back")
assert(SP.CyclePreset("Foo") == "Hard", "bad cycle falls back")

-- clamp config
local c = SP.ClampConfig(nil)
assert(c.Enabled == false, "nil config disabled")
assert(c.Preset == "Normal", "nil config preset")
local c2 = SP.ClampConfig({ Enabled = "yes", Preset = "Nope" })
assert(c2.Enabled == false, "bad enabled")
assert(c2.Preset == "Normal", "bad preset clamped")
local c3 = SP.ClampConfig({ Enabled = true, Preset = "Hard" })
assert(c3.Enabled == true, "enabled true")
assert(c3.Preset == "Hard", "preset hard")

-- disabled state: preset disabled means Enabled false
assert(SP.ClampConfig({}).Enabled == false, "default disabled")

-- apply preset
local scaling = { Enabled = false, EnemyHealthMultiplier = 1.0, EnemyDamageMultiplier = 1.0 }
local applied = SP.ApplyPreset(scaling, { Enabled = true, Preset = "Hard" })
assert(applied == true, "apply returns true")
assert(scaling.Enabled == true, "scaling enabled")
assert(scaling.EnemyHealthMultiplier == 1.5, "health mult")
assert(scaling.EnemyDamageMultiplier == 1.5, "damage mult")
-- disabled preset does not apply
local scaling2 = { Enabled = true, EnemyHealthMultiplier = 2.0, EnemyDamageMultiplier = 2.0 }
local applied2 = SP.ApplyPreset(scaling2, { Enabled = false, Preset = "Easy" })
assert(applied2 == false, "disabled returns false")
assert(scaling2.EnemyHealthMultiplier == 2.0, "unchanged when disabled")

print("PASS presets")