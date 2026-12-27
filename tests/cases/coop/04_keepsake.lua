local H = dofile("tests/helpers.lua")
local KS = H.load("game/scripts/KeepsakeSelection.lua")

-- normal case
local cfg = KS.ClampConfig({ Enabled = true, Player2Keepsake = "AthenaKeepsake" })
assert(KS.GetKeepsake(cfg, 2) == "AthenaKeepsake", "p2 keepsake")
assert(KS.GetKeepsake(cfg, 1) == nil, "p1 unchanged")

-- bad input
assert(KS.IsValidKeepsake("") == false, "empty invalid")
assert(KS.IsValidKeepsake("X") == true, "nonempty valid")
local c = KS.ClampConfig(nil)
assert(c.Enabled == false, "nil disabled")
assert(c.Player2Keepsake == "", "nil keepsake")
local c2 = KS.ClampConfig({ Enabled = "yes", Player2Keepsake = 5 })
assert(c2.Enabled == false, "bad enabled")
assert(c2.Player2Keepsake == "", "bad keepsake")

-- disabled state
assert(KS.ClampConfig({}).Enabled == false, "default disabled")
assert(KS.GetKeepsake({ Enabled = false, Player2Keepsake = "X" }, 2) == nil, "disabled returns nil")

-- late joiner: player 2 keepsake only when enabled
local c3 = KS.ClampConfig({ Enabled = true, Player2Keepsake = "HermesKeepsake" })
assert(KS.GetKeepsake(c3, 2) == "HermesKeepsake", "late joiner keepsake")

print("PASS keepsake")