local H = dofile("tests/helpers.lua")
local SHP = H.load("game/scripts/SharedHealthPool.lua")

-- normal case
assert(SHP.Combine(10, 20) == 30, "combine")
assert(SHP.ApplyDamage(30, 5) == 25, "damage")
assert(SHP.ApplyDamage(5, 10) == 0, "clamp at 0")

-- split
local sp = SHP.Split(30, 10, 20)
assert(sp.hp1 + sp.hp2 == 30, "split total")
assert(sp.hp1 == 10, "split hp1")
assert(sp.hp2 == 20, "split hp2")

-- bad input
assert(SHP.Combine("a", nil) == 0, "bad combine")
assert(SHP.ApplyDamage("x", 5) == 0, "bad damage total")
local sp2 = SHP.Split(30, 0, 0)
assert(sp2.hp1 == 0 and sp2.hp2 == 0, "zero max split")

-- clamp config
local c = SHP.ClampConfig(nil)
assert(c.Enabled == false, "nil disabled")
local c2 = SHP.ClampConfig({ Enabled = "yes" })
assert(c2.Enabled == false, "bad enabled")
local c3 = SHP.ClampConfig({ Enabled = true })
assert(c3.Enabled == true, "enabled true")

-- disabled state
assert(SHP.ClampConfig({}).Enabled == false, "default disabled")

-- late joiner
assert(SHP.AddPlayer(30, 15) == 45, "late joiner adds")

print("PASS shared health")