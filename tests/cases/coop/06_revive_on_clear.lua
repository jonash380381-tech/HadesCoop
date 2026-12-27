local H = dofile("tests/helpers.lua")

DebugPrint = function(args) end
GetDisplayName = function(args) return args and tostring(args.Text) or "" end

local ReviveOnClear = H.load("game/scripts/ReviveOnClear.lua")

-- disabled does nothing
local out = ReviveOnClear.Plan({ 2 }, true, { Enabled = false, HealthShare = 50 })
assert(#out == 0, "disabled must do nothing")

-- not cleared does nothing
out = ReviveOnClear.Plan({ 2 }, false, { Enabled = true, HealthShare = 50 })
assert(#out == 0, "not cleared must do nothing")

-- one dead revives with share
out = ReviveOnClear.Plan({ 2 }, true, { Enabled = true, HealthShare = 50 })
assert(#out == 1 and out[1].playerId == 2 and out[1].healthShare == 50, "one dead must revive")

-- both dead does nothing
out = ReviveOnClear.Plan({ 1, 2 }, true, { Enabled = true, HealthShare = 50 })
assert(#out == 0, "both dead must do nothing")

-- alive players untouched (not in list)
out = ReviveOnClear.Plan({}, true, { Enabled = true, HealthShare = 50 })
assert(#out == 0, "no dead must do nothing")

-- health share clamp low
local logged = 0
DebugPrint = function(args) logged = logged + 1 end
local s = ReviveOnClear.ClampHealthShare(5)
assert(s == 10, "low share clamped to 10")
assert(logged == 1, "bad value must log once")

-- health share clamp high
s = ReviveOnClear.ClampHealthShare(200)
assert(s == 100, "high share clamped to 100")

-- health share bad (nil)
s = ReviveOnClear.ClampHealthShare(nil)
assert(s == 50, "nil share defaults to 50")

-- valid no log
logged = 0
s = ReviveOnClear.ClampHealthShare(75)
assert(s == 75, "valid share unchanged")
assert(logged == 0, "valid value must not log")

-- late joiner not affected: player 2 alive not in dead list
out = ReviveOnClear.Plan({ 1 }, true, { Enabled = true, HealthShare = 40 })
assert(#out == 1 and out[1].playerId == 1, "only dead player revives")

print("PASS revive on clear")