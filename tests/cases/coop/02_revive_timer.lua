local H = dofile("tests/helpers.lua")
local RT = H.load("game/scripts/ReviveTimer.lua")

-- normal case
local s = RT.New()
RT.Start(s, 10, 5)
assert(s.DeadAt == 10, "dead at")
assert(RT.ShouldRevive(s, 14) == false, "not yet")
assert(RT.ShouldRevive(s, 15) == true, "ready at 5s")
RT.MarkRevived(s)
assert(RT.ShouldRevive(s, 20) == false, "already revived")

-- reset
RT.Reset(s)
assert(s.DeadAt == nil, "reset")

-- bad input
assert(RT.IsValidSeconds(0) == false, "0 invalid")
assert(RT.IsValidSeconds(61) == false, "61 invalid")
assert(RT.IsValidSeconds(5) == true, "5 valid")
local c = RT.ClampConfig(nil)
assert(c.Enabled == false, "nil disabled")
assert(c.Seconds == 5, "nil seconds")
local c2 = RT.ClampConfig({ Enabled = "x", Seconds = 100 })
assert(c2.Enabled == false, "bad enabled")
assert(c2.Seconds == 5, "bad seconds clamped")
local c3 = RT.ClampConfig({ Enabled = true, Seconds = 3 })
assert(c3.Enabled == true, "enabled")
assert(c3.Seconds == 3, "seconds 3")

-- disabled state
assert(RT.ClampConfig({}).Enabled == false, "default disabled")

-- late joiner: new timer state independent
local a = RT.New(); local b = RT.New()
RT.Start(a, 1, 2)
RT.Start(b, 5, 2)
assert(RT.ShouldRevive(a, 3) == true, "a ready")
assert(RT.ShouldRevive(b, 6) == false, "b not ready")

print("PASS revive timer")