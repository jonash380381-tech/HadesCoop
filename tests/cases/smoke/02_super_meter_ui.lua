-- SecondPlayerUI.UpdateSuperMeterUIReal calls SecondPlayerUi.UpdateSuperUIComponent
-- (not the global wrapper) and computes the right pip fill values.
-- SecondPlayerUi.UpdateSuperUIComponent ignores pip indexes without anchors.
local H = dofile("tests/helpers.lua")

ModRequire = function()
    return {}
end
local SecondPlayerUi = H.load("game/scripts/SecondPlayerUI.lua")

local animCalls, scaleCalls, textCalls = {}, {}, {}
SetAnimation = function(args) animCalls[#animCalls + 1] = args end
SetScaleX = function(args) scaleCalls[#scaleCalls + 1] = args end
ModifyTextBox = function(args) textCalls[#textCalls + 1] = args end
TableLength = function(t) return #t end
SuperUI = { BaseMoveThreshold = 100 }
UIScriptsDeferred = {}
CurrentRun = { Hero = { SuperCost = 100, SuperMeter = 150, SuperMeterLimit = 200 } }

local anchors = SecondPlayerUi.ScreenAnchors
anchors.SuperMeterIcon = 10
anchors.SuperPipBackingIds = { 11, 12 }
anchors.SuperPipIds = { 13, 14 }

local globalCalled = false
UpdateSuperUIComponent = function()
    globalCalled = true
    error("global UpdateSuperUIComponent wrapper must not be called")
end

local calls = {}
local originalUpdate = SecondPlayerUi.UpdateSuperUIComponent
SecondPlayerUi.UpdateSuperUIComponent = function(i, filled)
    calls[#calls + 1] = { i = i, filled = filled }
end

-- Two pips: 150 out of 200 meter with cost 100 -> fills 1 and 0.5.
SecondPlayerUi.UpdateSuperMeterUIReal()
assert(not globalCalled, "global wrapper must not be called")
assert(#calls == 2, "expected 2 pip updates, got " .. #calls)
assert(calls[1].i == 1 and calls[1].filled == 1, "pip 1 must be full")
assert(calls[2].i == 2 and calls[2].filled == 0.5, "pip 2 must be half full")
assert(UIScriptsDeferred.SuperMeterDirty == false, "SuperMeterDirty must be reset")
local lastText = textCalls[#textCalls]
assert(lastText and lastText.Id == 10 and lastText.Text == "UI_SuperText", "super text update must target the second player icon")

-- Three pips, full meter of 300 with cost 100 -> fills 1, 1, 1.
CurrentRun.Hero.SuperMeter = 300
CurrentRun.Hero.SuperMeterLimit = 300
anchors.SuperPipBackingIds = { 11, 12, 13 }
anchors.SuperPipIds = { 14, 15, 16 }
calls = {}
SecondPlayerUi.UpdateSuperMeterUIReal()
assert(#calls == 3, "expected 3 pip updates, got " .. #calls)
for i = 1, 3 do
    assert(calls[i].i == i and calls[i].filled == 1, "full meter pip " .. i .. " must be full")
end
assert(not globalCalled, "global wrapper must not be called for 3 pips")

-- Bounds guard on the real UpdateSuperUIComponent.
SecondPlayerUi.UpdateSuperUIComponent = originalUpdate
anchors.SuperPipBackingIds = { 11, 12 }
anchors.SuperPipIds = { 13, 14 }
animCalls, scaleCalls = {}, {}

SecondPlayerUi.UpdateSuperUIComponent(3, 1)
assert(#animCalls == 0 and #scaleCalls == 0, "index past the end must do nothing")
SecondPlayerUi.UpdateSuperUIComponent(0, 1)
assert(#animCalls == 0 and #scaleCalls == 0, "index 0 must do nothing")
anchors.SuperPipBackingIds = nil
SecondPlayerUi.UpdateSuperUIComponent(1, 1)
assert(#animCalls == 0 and #scaleCalls == 0, "missing pip list must do nothing")

anchors.SuperPipBackingIds = { 11, 12 }
SecondPlayerUi.UpdateSuperUIComponent(1, 0.5)
assert(#animCalls == 2 and #scaleCalls == 2, "valid index must draw both pips")

print("PASS 02_super_meter_ui")
