-- P1/P2 labels: runtime F8 hotkey registration and toggle behavior with
-- tracked markers, plus label creation/removal for present and new units.
local H = dofile("tests/helpers.lua")

local config = H.load("game/scripts/config.lua")
config.TextAbovePlayersEnabled = false
config.Player1HasOutline = true
config.Player2HasOutline = true

local modules = {
    ["config.lua"] = config,
}
ModRequire = function(path)
    local m = modules[path]
    if not m then
        error("unexpected ModRequire: " .. tostring(path))
    end
    return m
end

local outlines = {}
local textBoxes = {}
local destroyedTextBoxes = {}
local failCreateTextBox = false

MergeTables = function(a, b)
    local out = {}
    for k, v in pairs(a or {}) do out[k] = v end
    for k, v in pairs(b or {}) do out[k] = v end
    return out
end
AddOutline = function(args) outlines[#outlines + 1] = args end
CreateTextBox = function(args)
    textBoxes[#textBoxes + 1] = args
    if failCreateTextBox then
        error("text creation failed")
    end
    return args.Id
end
DestroyTextBox = function(args) destroyedTextBoxes[#destroyedTextBoxes + 1] = args end

local helper = H.load("game/scripts/PlayerVisibilityHelper.lua")
assert(type(helper.Markers) == "table", "Markers table must exist")

-- Initial markers with labels off: outlines only.
helper.AddPlayerMarkers(1, 100)
assert(#outlines == 1 and outlines[1].Id == 100, "P1 outline must be added")
assert(#textBoxes == 0, "no text label when labels are off")
helper.AddPlayerMarkers(2, 200)
assert(#outlines == 2 and outlines[2].Id == 200, "P2 outline must be added")
assert(outlines[2].G == 200, "P2 outline must use P2 config")
assert(#textBoxes == 0, "no P2 text label when labels are off")

-- Invalid unit is ignored.
local beforeUnit = helper.Markers[1].Unit
local beforeHasText = helper.Markers[1].HasText
helper.AddPlayerMarkers(1, nil)
assert(helper.Markers[1].Unit == beforeUnit and helper.Markers[1].HasText == beforeHasText, "invalid unit must not change markers")

-- ---------- ControlHooks hotkey registration ----------
local wrapped = {}
modules["../PlayerVisibilityHelper.lua"] = helper
modules["../CoopPlayers.lua"] = { GetPlayersCount = function() return 2 end }
modules["../HeroContext.lua"] = { RunWithHeroContext = function(hero, fn, args) fn(args) end }
modules["../HookUtils.lua"] = {
    wrap = function(name, fn) wrapped[name] = fn end,
    onPreFunction = function() end,
    onPostFunction = function() end,
    replace = function() end,
}
modules["../GameModifed.lua"] = { AdvancedTooltipModifedHandler = function() end }

OnControlPressed = function() end
local keyRegistration = nil
OnKeyPressed = function(args)
    keyRegistration = args
end

H.load("game/scripts/hooks/ControlHooks.lua")
assert(keyRegistration ~= nil, "ControlHooks must register the hotkey")
assert(keyRegistration[1] == "F8", "hotkey must be F8, got " .. tostring(keyRegistration[1]))
assert(keyRegistration.Name == "CoopToggleTextAbovePlayers", "hotkey name")
assert(type(keyRegistration[2]) == "function", "hotkey handler missing")
local ToggleHotkey = keyRegistration[2]

-- First press: labels turn on for both existing heroes.
ToggleHotkey({})
assert(config.TextAbovePlayersEnabled == true, "F8 must turn labels on")
assert(#textBoxes == 2, "F8 must create labels for both heroes, got " .. #textBoxes)
local byId = {}
for _, tb in ipairs(textBoxes) do byId[tb.Id] = tb end
assert(byId[100] and byId[100].Text == "P1", "P1 label on unit 100")
assert(byId[200] and byId[200].Text == "P2", "P2 label on unit 200")

-- Second press: labels turn off and text boxes are destroyed by unit id.
ToggleHotkey({})
assert(config.TextAbovePlayersEnabled == false, "F8 must turn labels off")
assert(#destroyedTextBoxes == 2, "F8 must destroy both labels")
local destroyedIds = {}
for _, d in ipairs(destroyedTextBoxes) do destroyedIds[d.Id] = true end
assert(destroyedIds[100] and destroyedIds[200], "destroyed labels must use unit ids")
assert(helper.Markers[1].HasText == false and helper.Markers[2].HasText == false, "markers must remember labels are off")

-- Third press: labels come back.
ToggleHotkey({})
assert(config.TextAbovePlayersEnabled == true, "F8 must turn labels on again")
assert(#textBoxes == 4, "labels must be created again")
assert(#destroyedTextBoxes == 2, "no extra destroys")

-- New marker while labels are on: gets a label and replaces the old marker.
textBoxes = {}
destroyedTextBoxes = {}
helper.AddPlayerMarkers(2, 201)
assert(#destroyedTextBoxes == 1 and destroyedTextBoxes[1].Id == 200, "old P2 label must be destroyed on new unit")
assert(#textBoxes == 1 and textBoxes[1].Id == 201 and textBoxes[1].Text == "P2", "new P2 label must be created")

-- Toggle off: destroys P1 label and the new P2 label only.
destroyedTextBoxes = {}
ToggleHotkey({})
assert(#destroyedTextBoxes == 2, "expected 100 and 201 destroys, got " .. #destroyedTextBoxes)
destroyedIds = {}
for _, d in ipairs(destroyedTextBoxes) do destroyedIds[d.Id] = true end
assert(destroyedIds[100] and destroyedIds[201], "labels 100 and 201 must be destroyed")
assert(destroyedIds[200] == nil, "old label 200 must not be destroyed twice")

-- Creation failure must not raise or mark the label as present.
failCreateTextBox = true
textBoxes = {}
destroyedTextBoxes = {}
ToggleHotkey({}) -- turn on; both CreateTextBox calls fail inside pcall
assert(config.TextAbovePlayersEnabled == true, "config still flips when creation fails")
assert(helper.Markers[1].HasText == false and helper.Markers[2].HasText == false, "failed labels must not be marked present")
assert(#destroyedTextBoxes == 0, "failed labels must not be destroyed")
ToggleHotkey({}) -- turn off; nothing to destroy
assert(config.TextAbovePlayersEnabled == false, "labels turn off after failure")
assert(#destroyedTextBoxes == 0, "no destroys for failed labels")
failCreateTextBox = false

-- Toggle without markers just flips the config safely.
helper.Markers = {}
ToggleHotkey({})
assert(config.TextAbovePlayersEnabled == true, "toggle without markers")
ToggleHotkey({})
assert(config.TextAbovePlayersEnabled == false, "toggle back without markers")

print("Label hotkey tests: all cases passed")
