local H = dofile("tests/helpers.lua")

local played = {}
DebugPrint = function(args) end
PlaySound = function(args) played[#played + 1] = args end
local AudioRouter = H.load("game/scripts/AudioRouter.lua")

local p1 = { ObjectId = 40001, IsDead = false }
local p2 = { ObjectId = 40002, IsDead = false }
local dead = { ObjectId = 40003, IsDead = true }

-- player 1 dash plays once
played = {}
AudioRouter.ResetFrame()
AudioRouter.Play("/SFX/Dash", p1)
assert(#played == 1, "p1 dash must play once")
assert(played[1].Id == 40001, "p1 dash at p1 position")

-- player 2 dash plays once at p2 position
played = {}
AudioRouter.ResetFrame()
AudioRouter.Play("/SFX/Dash", p2)
assert(#played == 1, "p2 dash must play once")
assert(played[1].Id == 40002, "p2 dash at p2 position")

-- both dashing plays two sounds
played = {}
AudioRouter.ResetFrame()
AudioRouter.Play("/SFX/Dash", p1)
AudioRouter.Play("/SFX/Dash", p2)
assert(#played == 2, "both dashing must play two sounds")

-- per-frame cap holds
played = {}
AudioRouter.ResetFrame()
AudioRouter.PER_FRAME_CAP = 2
local dropped = 0
local origDebug = DebugPrint
DebugPrint = function(args) dropped = dropped + 1 end
AudioRouter.Play("/SFX/Dash", p1)
AudioRouter.Play("/SFX/Dash", p1)
AudioRouter.Play("/SFX/Dash", p1)
assert(#played == 2, "cap must hold at 2")
assert(dropped >= 1, "cap drop must log")
AudioRouter.PER_FRAME_CAP = 4
DebugPrint = origDebug

-- dead player plays nothing
played = {}
AudioRouter.ResetFrame()
local ok = AudioRouter.Play("/SFX/Dash", dead)
assert(ok == false, "dead player must not play")
assert(#played == 0, "dead player plays nothing")

-- nil hero plays nothing
played = {}
AudioRouter.ResetFrame()
local ok2 = AudioRouter.Play("/SFX/Dash", nil)
assert(ok2 == false, "nil hero must not play")
assert(#played == 0, "nil hero plays nothing")

print("PASS audio router")