local H = dofile("tests/helpers.lua")
local TR = H.load("game/scripts/TwoPlayerReport.lua")

local function read(path)
    local f = assert(io.open(path, "r"))
    local s = f:read("*a")
    f:close()
    return s
end

-- healthy
local report, ok = TR.Analyze(read("tests/fixtures/twoplayerlog_good/player.log"))
assert(ok == true, "good ok")
assert(report:find("RESULT: OK"), "good report")

-- player 2 got nothing
local report2, ok2 = TR.Analyze(read("tests/fixtures/twoplayerlog_p2nothing/player.log"))
assert(ok2 == false, "p2nothing not ok")
assert(report2:find("MISMATCH"), "p2nothing report")

-- both picks landed on player 1
local report3, ok3 = TR.Analyze(read("tests/fixtures/twoplayerlog_bothp1/player.log"))
assert(ok3 == false, "bothp1 not ok")
assert(report3:find("MISMATCH"), "bothp1 report")

-- no owner
local report4, ok4 = TR.Analyze(read("tests/fixtures/twoplayerlog_noowner/player.log"))
assert(ok4 == false, "noowner not ok")
assert(report4:find("no owner"), "noowner report")

print("PASS two-player log checker")