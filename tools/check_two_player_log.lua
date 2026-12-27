-- Reads a Player.log and reports two-player choice balance.
-- Usage: lua tools/check_two_player_log.lua <Player.log>
local path = arg and arg[1]
if not path then
    print("usage: lua tools/check_two_player_log.lua <Player.log>")
    os.exit(2)
end
local f = io.open(path, "r")
if not f then
    print("cannot open: " .. tostring(path))
    os.exit(2)
end
local content = f:read("*a")
f:close()

-- load module
package.path = package.path .. ";game/scripts/?.lua"
local ok, TR = pcall(require, "TwoPlayerReport")
if not ok then
    -- fallback: dofile
    TR = dofile("game/scripts/TwoPlayerReport.lua")
end

local report, okFlag = TR.Analyze(content)
print(report)
if okFlag then os.exit(0) else os.exit(1) end