local H = dofile("tests/helpers.lua")
local S = H.load("game/scripts/ScalingUtils.lua")

-- IsValidMultiplier: only finite numbers greater than 0 are valid.
assert(S.IsValidMultiplier(1) == true, "1 is valid")
assert(S.IsValidMultiplier(0.5) == true, "0.5 is valid")
assert(S.IsValidMultiplier(100) == true, "100 is valid")
assert(S.IsValidMultiplier(nil) == false, "nil is invalid")
assert(S.IsValidMultiplier(0) == false, "zero is invalid")
assert(S.IsValidMultiplier(-1) == false, "negative is invalid")
assert(S.IsValidMultiplier(0/0) == false, "NaN is invalid")
assert(S.IsValidMultiplier(math.huge) == false, "+inf is invalid")
assert(S.IsValidMultiplier(-math.huge) == false, "-inf is invalid")
assert(S.IsValidMultiplier("1") == false, "string is invalid")
assert(S.IsValidMultiplier(true) == false, "boolean is invalid")
assert(S.IsValidMultiplier({}) == false, "table is invalid")

-- GetMultiplier: invalid or disabled scaling always yields 1.
local config = { EnemyScaling = { Enabled = true, EnemyHealthMultiplier = 1.5 } }
assert(S.GetMultiplier(config, "EnemyHealthMultiplier") == 1.5, "valid multiplier returned")
assert(S.GetMultiplier(nil, "EnemyHealthMultiplier") == 1, "nil config yields 1")
assert(S.GetMultiplier({}, "EnemyHealthMultiplier") == 1, "missing scaling yields 1")
assert(S.GetMultiplier({ EnemyScaling = { Enabled = false, EnemyHealthMultiplier = 2.0 } }, "EnemyHealthMultiplier") == 1, "disabled yields 1")

for _, bad in ipairs({ nil, 0, -1, 0/0, math.huge, "1", true, {} }) do
    local c = { EnemyScaling = { Enabled = true, EnemyHealthMultiplier = bad } }
    assert(S.GetMultiplier(c, "EnemyHealthMultiplier") == 1, "bad multiplier yields 1: " .. tostring(bad))
end

-- GetMultiplier reads the requested key independently.
local c2 = { EnemyScaling = { Enabled = true, EnemyHealthMultiplier = 2.0, EnemyDamageMultiplier = 3.0 } }
assert(S.GetMultiplier(c2, "EnemyHealthMultiplier") == 2.0, "health key")
assert(S.GetMultiplier(c2, "EnemyDamageMultiplier") == 3.0, "damage key")
assert(S.GetMultiplier(c2, "MissingKey") == 1, "missing key yields 1")

print("PASS ScalingUtils edge cases")