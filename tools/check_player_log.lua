-- tools/check_player_log.lua <logfile>
local path = arg[1]
if not path then
    io.write("usage: check_player_log.lua <logfile>\n")
    os.exit(2)
end
local f = io.open(path, "r")
if not f then
    io.write("ERROR: cannot open " .. tostring(path) .. "\n")
    os.exit(2)
end
local lines = {}
for line in f:lines() do
    lines[#lines + 1] = line
end
f:close()
local text = table.concat(lines, "\n")

-- Proof markers for the 15 steps in docs/in-game-test-session.md
local markers = {
    [1] = "Co-op game mode",
    [2] = "controllers listed",
    [3] = "health drops",
    [4] = "Enemy scaling",
    [5] = "F8",
    [6] = "reward granted",
    [7] = "Shared",
    [8] = "saved",
    [9] = "revived",
    [10] = "rejoin",
    [11] = "labels toggle",
    [12] = "armor",
    [13] = "keyboard",
    [14] = "safe defaults",
    [15] = "clean exit",
}

local coopLines = {}
for _, line in ipairs(lines) do
    if line:find("COOP:", 1, true) then
        coopLines[#coopLines + 1] = line
    end
end

local errors = {}
for _, line in ipairs(coopLines) do
    local lower = line:lower()
    if lower:find("error") or lower:find("fail") or lower:find("wasn't saved") or lower:find("missing") then
        errors[#errors + 1] = line
    end
end

local allPass = true
local passCount = 0
for step = 1, 15 do
    local marker = markers[step]
    local present = marker and text:find(marker, 1, true) ~= nil
    if present then
        passCount = passCount + 1
        io.write(string.format("Step %02d: PASS\n", step))
    else
        allPass = false
        io.write(string.format("Step %02d: FAIL (missing '%s')\n", step, marker))
    end
end
io.write(string.format("\nSteps passed: %d/15\n", passCount))
io.write("\nCOOP: lines found: " .. #coopLines .. "\n")
for _, line in ipairs(coopLines) do
    io.write("  " .. line .. "\n")
end

if #errors > 0 then
    allPass = false
    io.write("\nCOOP: errors/warnings: " .. #errors .. "\n")
    for _, line in ipairs(errors) do
        io.write("  " .. line .. "\n")
    end
end

if allPass then
    io.write("\nRESULT: ALL STEPS PASS\n")
    os.exit(0)
else
    io.write("\nRESULT: FAILURES FOUND\n")
    os.exit(1)
end