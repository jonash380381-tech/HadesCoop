local H = dofile("tests/helpers.lua")

DebugPrint = function(args) end
local ConfigDump = H.load("game/scripts/ConfigDump.lua")

local config = {
    LootDelivery = "RoomDuplicated",
    SafeMode = false,
    Debug = { TwoPlayerLog = false },
}

-- off: returns nil
local lines = ConfigDump.Dump(config, false)
assert(lines == nil, "dump must be nil when debug off")

-- on: lists settings
lines = ConfigDump.Dump(config, true)
assert(type(lines) == "table", "dump must return table when on")
assert(#lines > 0, "dump must have lines")

-- compare against config keys (top-level)
local found = {}
for _, l in ipairs(lines) do
    local key = l:match("^(.-) =")
    if key then found[key] = true end
end
-- nested keys use dots; check top-level present as prefix
for k, _ in pairs(config) do
    local present = false
    for key, _ in pairs(found) do
        if key == k or key:sub(1, #k + 1) == k .. "." then present = true end
    end
    assert(present, "missing setting: " .. tostring(k))
end

-- values are active ones
local hasSafeMode = false
for _, l in ipairs(lines) do
    if l:find("SafeMode = false", 1, true) then hasSafeMode = true end
end
assert(hasSafeMode, "dump must show active value")

print("PASS config dump")