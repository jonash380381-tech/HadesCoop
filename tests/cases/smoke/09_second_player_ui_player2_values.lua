-- SecondPlayerUI reads player 2 values for health, super meter and gun ammo.
local H = dofile("tests/helpers.lua")

ModRequire = function(path)
    if path == "CoopPlayers.lua" then
        return {
            GetHero = function(id)
                if id == 2 then return hero2 end
                return hero1
            end,
        }
    end
    return {}
end

hero1 = { Health = 10, MaxHealth = 100, SuperMeter = 1, SuperMeterLimit = 10, SuperCost = 5, Weapons = {} }
hero2 = { Health = 77, MaxHealth = 200, RallyHealth = { Store = 5 }, SuperMeter = 9, SuperMeterLimit = 20, SuperCost = 4, Weapons = { GunWeapon = true }, ObjectId = 99 }

local SecondPlayerUi = H.load("game/scripts/SecondPlayerUI.lua")

local textCalls, animCalls, scaleCalls = {}, {}, {}
ModifyTextBox = function(args) textCalls[#textCalls + 1] = args end
SetAnimation = function(args) animCalls[#animCalls + 1] = args end
SetScaleX = function(args) scaleCalls[#scaleCalls + 1] = args end
SetAnimationFrameTarget = function() end
TableLength = function(t) return #t end
SuperUI = { BaseMoveThreshold = 100, PipXWidth = 10 }
UIScriptsDeferred = {}
CurrentRun = { Hero = hero1 }
local anchors = SecondPlayerUi.ScreenAnchors
anchors.HealthBack = 1
anchors.HealthFill = 2
anchors.HealthRally = 3
anchors.SuperMeterIcon = 10
anchors.SuperPipBackingIds = { 11, 12 }
anchors.SuperPipIds = { 13, 14 }
anchors.GunUI = 20
HeroHasTrait = function() return false end
PulseText = function() end
Color = { White = 1, Red = 2 }

-- Health UI must use player 2 values (77/200), not player 1 (10/100).
SecondPlayerUi.UpdateHealthUI()
local lastText = textCalls[#textCalls]
assert(lastText.LuaValue.Current == 77, "health current must be player 2")
assert(lastText.LuaValue.Maximum == 200, "health max must be player 2")

-- Super meter must use player 2 values.
local calls = {}
SecondPlayerUi.UpdateSuperUIComponent = function(i, filled) calls[#calls + 1] = { i = i, filled = filled } end
SecondPlayerUi.UpdateSuperMeterUIReal()
local superText = nil
for i = #textCalls, 1, -1 do
    if textCalls[i].Id == 10 then superText = textCalls[i]; break end
end
assert(superText.LuaValue.Current == 9, "super current must be player 2")
assert(superText.LuaValue.Maximum == 20, "super max must be player 2")

-- Gun UI must use player 2 ObjectId for ammo.
local propCalls = {}
GetWeaponProperty = function(args) propCalls[#propCalls + 1] = args; return 7 end
GetWeaponMaxAmmo = function(args) propCalls[#propCalls + 1] = args; return 12 end
SecondPlayerUi.UpdateGunUI({})
assert(#propCalls >= 1, "gun ammo must be read")
assert(propCalls[1].Id == 99, "gun ammo must use player 2 ObjectId")

print("PASS 09_second_player_ui_player2_values")