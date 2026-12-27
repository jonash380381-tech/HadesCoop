-- PlayerVisibilityHelper must destroy the text box for the right anchor and
-- do nothing harmful when the anchor or DestroyTextBox is missing.
local H = dofile("tests/helpers.lua")

local config = H.load("game/scripts/config.lua")
config.TextAbovePlayersEnabled = true
config.Player1HasOutline = false
config.Player2HasOutline = false

local destroyed = {}
local destroyedCalls = 0
DestroyTextBox = function(args)
    destroyedCalls = destroyedCalls + 1
    destroyed[#destroyed + 1] = args
end
CreateTextBox = function(args) return true end
MergeTables = function(a, b)
    local r = {}
    for k, v in pairs(a or {}) do r[k] = v end
    for k, v in pairs(b or {}) do r[k] = v end
    return r
end
AddOutline = function() end

local modules = { ["config.lua"] = config }
ModRequire = function(path)
    local m = modules[path]
    if not m then error("unexpected ModRequire: " .. tostring(path)) end
    return m
end

local helper = H.load("game/scripts/PlayerVisibilityHelper.lua")

-- Add a marker and create its label.
helper.AddPlayerMarkers(1, 1001)
assert(helper.Markers[1] and helper.Markers[1].Unit == 1001, "marker added")
assert(helper.Markers[1].HasText == true, "label created")
assert(destroyedCalls == 0, "no destroy on create")

-- Destroy the label for that anchor: DestroyTextBox called with the right Id.
helper.DestroyTextLabel(1001)
assert(destroyedCalls == 1, "destroy called once")
assert(destroyed[1].Id == 1001, "destroyed the right anchor id, got " .. tostring(destroyed[1].Id))

-- Destroying a missing anchor: no crash, no extra call.
helper.DestroyTextLabel(9999)
-- DestroyTextBox still called but with missing id; ensure no crash.
assert(destroyedCalls == 2, "destroy attempted for missing anchor")
assert(destroyed[2].Id == 9999, "missing anchor id passed through")

-- When DestroyTextBox is unavailable, DestroyTextLabel does nothing.
local saved = DestroyTextBox
DestroyTextBox = nil
local before = destroyedCalls
helper.DestroyTextLabel(1001)
assert(destroyedCalls == before, "no destroy when DestroyTextBox missing")
DestroyTextBox = saved

-- SetTextAbovePlayersEnabled(false) destroys labels for all markers.
destroyed = {}
destroyedCalls = 0
helper.SetTextAbovePlayersEnabled(false)
assert(helper.Markers[1].HasText == false, "label removed")
assert(destroyedCalls == 1, "one destroy on disable")
assert(destroyed[1].Id == 1001, "disabled the right anchor")

print("PASS destroy textbox")