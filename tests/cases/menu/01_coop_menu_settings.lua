-- Co-op menu settings page: Settings button on the controller screen, the
-- settings screen itself, config changes, label refresh, back/cancel flow and
-- the original controller selection flow.
local H = dofile("tests/helpers.lua")

local ScalingUtils = H.load("game/scripts/ScalingUtils.lua")
local NumberFormat = H.load("game/scripts/NumberFormat.lua")
local ScalingPresets = H.load("game/scripts/ScalingPresets.lua")
local ReviveTimer = H.load("game/scripts/ReviveTimer.lua")
local SharedHealthPool = H.load("game/scripts/SharedHealthPool.lua")
local KeepsakeSelection = H.load("game/scripts/KeepsakeSelection.lua")
local AspectSelection = H.load("game/scripts/AspectSelection.lua")
local MenuSections = H.load("game/scripts/MenuSections.lua")
local SafeMode = H.load("game/scripts/SafeMode.lua")
local ConfigDump = H.load("game/scripts/ConfigDump.lua")
local config = H.load("game/scripts/config.lua")
local debugMessages = {}
DebugPrint = function(args) debugMessages[#debugMessages + 1] = args and args.Text end
config.LootDelivery = "RoomDuplicated"
config.TextAbovePlayersEnabled = false
config.Player1HasOutline = true
config.Player2HasOutline = true
config.EnemyScaling = {
    Enabled = false,
    EnemyHealthMultiplier = 1.0,
    EnemyDamageMultiplier = 1.0,
}

local savedCount = 0
local loadedPath = nil
local ConfigStore = {
    DefaultPath = function() return "test-user-config.txt" end,
    Load = function(path) loadedPath = path; return nil end,
    Apply = function() return 0 end,
    Save = function() savedCount = savedCount + 1; return true end,
}

local modules = {
    ["config.lua"] = config,
    ["ConfigStore.lua"] = ConfigStore,
    ["ScalingUtils.lua"] = ScalingUtils,
    ["NumberFormat.lua"] = NumberFormat,
    ["ScalingPresets.lua"] = ScalingPresets,
    ["ReviveTimer.lua"] = ReviveTimer,
    ["SharedHealthPool.lua"] = SharedHealthPool,
    ["KeepsakeSelection.lua"] = KeepsakeSelection,
    ["AspectSelection.lua"] = AspectSelection,
    ["MenuSections.lua"] = MenuSections,
    ["SafeMode.lua"] = SafeMode,
    ["ConfigDump.lua"] = ConfigDump,
}
ModRequire = function(path)
    local m = modules[path]
    if not m then
        error("unexpected ModRequire: " .. tostring(path))
    end
    return m
end

-- ---------- GUI stubs ----------
local screens = {}

local function NewComponent(screen, kind)
    local comp = {
        screen = screen,
        kind = kind,
        text = nil,
        textKey = nil,
        texts = {},
        handlers = {},
    }
    function comp:SetText(text)
        self.text = text
        self.texts[#self.texts + 1] = text
    end
    function comp:SetTextLocalizationKey(key)
        self.textKey = key
        self.text = key
    end
    function comp:UseDefaultText() end
    function comp:AddActivationHandler(fn)
        self.handlers[#self.handlers + 1] = fn
    end
    function comp:Activate()
        for _, fn in ipairs(self.handlers) do
            fn()
        end
    end
    return comp
end

local function NewScreen()
    local s = {
        reflections = {},
        reflectionOrder = {},
        components = {},
        definitions = nil,
        exitCount = 0,
        cancelHandler = nil,
        lowerInputBlock = false,
        createdBack = false,
        createdBackground = false,
        createdTitle = false,
    }
    function s:CreateBack() self.createdBack = true end
    function s:CreateBackground() self.createdBackground = true end
    function s:CreateTitleText() self.createdTitle = true end
    function s:SetLowerInputBlock(value) self.lowerInputBlock = value end
    function s:CreateCancelButton(fn) self.cancelHandler = fn end
    function s:AddReflection(name, comp)
        self.reflections[name] = comp
        self.reflectionOrder[#self.reflectionOrder + 1] = name
    end
    function s:LoadDefenitions(path) self.definitions = path end
    function s:ExitScreen() self.exitCount = self.exitCount + 1 end
    return s
end

CreateMenuScreen = function()
    local screen = NewScreen()
    screens[#screens + 1] = screen
    return screen
end

CreateGUIComponentButton = function(screen)
    local comp = NewComponent(screen, "button")
    screen.components[#screen.components + 1] = comp
    return comp
end

CreateGUIComponentTextBox = function(screen)
    local comp = NewComponent(screen, "textbox")
    screen.components[#screen.components + 1] = comp
    return comp
end

-- ---------- game stubs ----------
local useMouse = true
local useGamepadGlyphs = false
GetConfigOptionValue = function(args)
    if args.Name == "UseMouse" then
        return useMouse
    elseif args.Name == "UseGamepadGlyphs" then
        return useGamepadGlyphs
    end
    return false
end
CoopGetPlayerGamepad = function() return 0 end
GetDisplayName = function(args)
    if args.Text == "CoopMenu_PlayerController" then
        return "Player $PlayerIndex: $Controller"
    elseif args.Text == "CoopMenu_Gamepad" then
        return "Gamepad " .. tostring(args.Param)
    elseif args.Text == "CoopMenu_LabelsAbovePlayers" then
        return "Labels above players"
    elseif args.Text == "CoopMenu_P1Outline" then
        return "P1 outline"
    elseif args.Text == "CoopMenu_P2Outline" then
        return "P2 outline"
    elseif args.Text == "CoopMenu_EnemyScaling" then
        return "Enemy scaling"
    elseif args.Text == "CoopMenu_EnemyHealth" then
        return "Enemy health"
    elseif args.Text == "CoopMenu_EnemyDamage" then
        return "Enemy damage"
    elseif args.Text == "CoopMenu_Weapon" then
        return "P2 weapon"
    elseif args.Text == "CoopMenu_AspectValue" then
        return "P2 aspect"
    elseif args.Text == "CoopMenu_Default" then
        return "Default"
    elseif args.Text == "CoopMenu_WeaponSword" then
        return "Sword"
    elseif args.Text == "CoopMenu_WeaponSpear" then
        return "Spear"
    elseif args.Text == "CoopMenu_WeaponShield" then
        return "Shield"
    elseif args.Text == "CoopMenu_WeaponBow" then
        return "Bow"
    elseif args.Text == "CoopMenu_WeaponFist" then
        return "Fists"
    elseif args.Text == "CoopMenu_WeaponGun" then
        return "Gun"
    elseif args.Text == "CoopMenu_On" then
        return "ON"
    elseif args.Text == "CoopMenu_Off" then
        return "OFF"
    elseif args.Text == "CoopMenu_Back" then
        return "Back"
    elseif args.Text == "CoopMenu_LootMode" then
        return "Loot mode"
    elseif args.Text == "CoopMenu_ChangesNextRun" then
        return "Changes apply to the next run."
    elseif args.Text == "CoopMenu_SetInConfig" then
        return "(set in config.lua)"
    elseif args.Text == "CoopMenu_MissingError" then
        return "Error description is missing :D"
    elseif args.Text == "CoopMenu_SettingsError" then
        return "COOP: could not open settings menu: "
    end
    return tostring(args.Text)
end
local tempRuntimeData = {}
SetTempRuntimeData = function(key, value) tempRuntimeData[key] = value end
local profilesOpened = 0
MainMenuOpenProfiles = function() profilesOpened = profilesOpened + 1 end

local gamemodeName = nil
local gamemodeCallback = nil
MainMenuAPIAddGamemode = function(name, callback)
    gamemodeName = name
    gamemodeCallback = callback
end

H.load("game/scripts/CoopMenu.lua")
assert(gamemodeName == "Coop", "Co-op gamemode must be registered")
assert(type(gamemodeCallback) == "function", "gamemode callback missing")

gamemodeCallback("Coop")
assert(#screens == 1, "expected one main menu screen")
local main = screens[1]

assert(main.definitions == "../Mods/TN_CoopMod/ControllerSelectionMenuScreen.sjson", "main definitions path")
assert(main.reflections.mMessageText and main.reflections.mMessageText.kind == "textbox", "main message text")
assert(main.reflections.mControllerPress and main.reflections.mControllerPress.kind == "button", "main controller button")
local mainButton = main.reflections.mControllerPress
assert(mainButton.textKey == "CoopMenu_P1Press", "initial main button text key")
local settingsButton = main.reflections.mSettingsButton
assert(settingsButton and settingsButton.kind == "button", "Settings button must be reflected on the main screen")
assert(settingsButton.textKey == "CoopMenu_Settings", "Settings button must use the CoopMenu_Settings key")
assert(main.cancelHandler ~= nil, "main cancel handler missing")

-- ---------- open settings ----------
settingsButton:Activate()
assert(#screens == 2, "Settings button must create one settings screen")
local settings = screens[2]
assert(main.exitCount == 0, "main screen must stay open under settings")
assert(settings.definitions == "../Mods/TN_CoopMod/CoopSettingsMenuScreen.sjson", "settings definitions path")
assert(settings.createdBack and settings.createdBackground and settings.createdTitle, "settings screen decoration")
assert(settings.lowerInputBlock == true, "settings screen must block lower input")
assert(type(settings.cancelHandler) == "function", "settings cancel handler missing")

local labelsButton = settings.reflections.mTextLabelsButton
local p1OutlineButton = settings.reflections.mPlayer1OutlineButton
local p2OutlineButton = settings.reflections.mPlayer2OutlineButton
local scalingButton = settings.reflections.mEnemyScalingButton
local healthButton = settings.reflections.mEnemyHealthButton
local damageButton = settings.reflections.mEnemyDamageButton
local weaponButton = settings.reflections.mWeaponButton
local aspectValueButton = settings.reflections.mAspectValueButton
local backButton = settings.reflections.mBackButton
local infoText = settings.reflections.mMessageText
assert(labelsButton and labelsButton.kind == "button", "Labels button missing")
assert(p1OutlineButton and p1OutlineButton.kind == "button", "P1 outline button missing")
assert(p2OutlineButton and p2OutlineButton.kind == "button", "P2 outline button missing")
assert(scalingButton and scalingButton.kind == "button", "Enemy scaling button missing")
assert(healthButton and healthButton.kind == "button", "Enemy health button missing")
assert(damageButton and damageButton.kind == "button", "Enemy damage button missing")
assert(weaponButton and weaponButton.kind == "button", "Weapon button missing")
assert(aspectValueButton and aspectValueButton.kind == "button", "Aspect value button missing")
assert(backButton and backButton.kind == "button", "Back button missing")
assert(infoText and infoText.kind == "textbox", "Settings info text missing")

-- Initial labels equal config.lua defaults.
assert(labelsButton.text == "Labels above players: OFF", "initial labels text: " .. tostring(labelsButton.text))
assert(p1OutlineButton.text == "P1 outline: ON", "initial P1 outline text: " .. tostring(p1OutlineButton.text))
assert(p2OutlineButton.text == "P2 outline: ON", "initial P2 outline text: " .. tostring(p2OutlineButton.text))
assert(scalingButton.text == "Enemy scaling: OFF", "initial scaling text: " .. tostring(scalingButton.text))
assert(healthButton.text == "Enemy health: 1.0x", "initial health text: " .. tostring(healthButton.text))
assert(damageButton.text == "Enemy damage: 1.0x", "initial damage text: " .. tostring(damageButton.text))
assert(weaponButton.text == "P2 weapon: Default", "initial weapon text: " .. tostring(weaponButton.text))
assert(aspectValueButton.text == "P2 aspect: 1", "initial aspect text: " .. tostring(aspectValueButton.text))
assert(backButton.text == "Back", "Back button text: " .. tostring(backButton.text))
assert(infoText.text:find("Loot mode: RoomDuplicated", 1, true), "Loot mode must be shown: " .. tostring(infoText.text))
assert(infoText.text:find("config.lua", 1, true), "Loot mode line must point to config.lua")
assert(infoText.text:find("next run", 1, true), "Settings hint must say changes apply next run")

-- Opening settings again while it is open must not create a second screen.
settingsButton:Activate()
assert(#screens == 2, "Settings must not open twice while already open")

-- ---------- toggles ----------
labelsButton:Activate()
assert(config.TextAbovePlayersEnabled == true, "Labels toggle ON")
assert(labelsButton.text == "Labels above players: ON", "Labels text ON")
labelsButton:Activate()
assert(config.TextAbovePlayersEnabled == false, "Labels toggle OFF")
assert(labelsButton.text == "Labels above players: OFF", "Labels text OFF")
assert(loadedPath == "test-user-config.txt", "user config loaded from default path")
assert(savedCount > 0, "menu changes saved to user config")

p1OutlineButton:Activate()
assert(config.Player1HasOutline == false and p1OutlineButton.text == "P1 outline: OFF", "P1 outline toggle")
p2OutlineButton:Activate()
assert(config.Player2HasOutline == false and p2OutlineButton.text == "P2 outline: OFF", "P2 outline toggle")

scalingButton:Activate()
assert(config.EnemyScaling.Enabled == true and scalingButton.text == "Enemy scaling: ON", "Enemy scaling toggle")

healthButton:Activate()
assert(config.EnemyScaling.EnemyHealthMultiplier == 1.25 and healthButton.text == "Enemy health: 1.25x", "health 1.25")
healthButton:Activate()
assert(config.EnemyScaling.EnemyHealthMultiplier == 1.5 and healthButton.text == "Enemy health: 1.5x", "health 1.5")
healthButton:Activate()
assert(config.EnemyScaling.EnemyHealthMultiplier == 2.0 and healthButton.text == "Enemy health: 2.0x", "health 2.0")
healthButton:Activate()
assert(config.EnemyScaling.EnemyHealthMultiplier == 1.0 and healthButton.text == "Enemy health: 1.0x", "health wrap to 1.0")
config.EnemyScaling.EnemyHealthMultiplier = 1.3
healthButton:Activate()
assert(config.EnemyScaling.EnemyHealthMultiplier == 1.5 and healthButton.text == "Enemy health: 1.5x", "custom value snaps up to 1.5")
config.EnemyScaling.EnemyHealthMultiplier = 3.0
healthButton:Activate()
assert(config.EnemyScaling.EnemyHealthMultiplier == 1.0 and healthButton.text == "Enemy health: 1.0x", "value above max wraps to 1.0")

config.EnemyScaling.EnemyHealthMultiplier = "bad"
config.EnemyScaling.EnemyDamageMultiplier = nil
healthButton:Activate()
assert(config.EnemyScaling.EnemyHealthMultiplier == 1.25 and healthButton.text == "Enemy health: 1.25x", "bad health value normalized")
assert(config.EnemyScaling.EnemyDamageMultiplier == 1.0 and damageButton.text == "Enemy damage: 1.0x", "missing damage value normalized")
damageButton:Activate()
assert(config.EnemyScaling.EnemyDamageMultiplier == 1.25 and damageButton.text == "Enemy damage: 1.25x", "damage 1.25")

-- ---------- player 2 weapon and aspect choices ----------
weaponButton:Activate()
assert(config.AspectSelection.Player2Weapon == "SwordWeapon", "weapon: first option")
assert(weaponButton.text == "P2 weapon: Sword", "weapon label: " .. tostring(weaponButton.text))
weaponButton:Activate()
assert(config.AspectSelection.Player2Weapon == "SpearWeapon", "weapon: second option")
assert(weaponButton.text == "P2 weapon: Spear", "weapon label: " .. tostring(weaponButton.text))
weaponButton:Activate()
assert(config.AspectSelection.Player2Weapon == "ShieldWeapon" and weaponButton.text == "P2 weapon: Shield", "weapon label Shield")
weaponButton:Activate()
assert(config.AspectSelection.Player2Weapon == "BowWeapon" and weaponButton.text == "P2 weapon: Bow", "weapon label Bow")
weaponButton:Activate()
assert(config.AspectSelection.Player2Weapon == "FistWeapon" and weaponButton.text == "P2 weapon: Fists", "weapon label Fists")
weaponButton:Activate()
assert(config.AspectSelection.Player2Weapon == "GunWeapon", "weapon: last option")
assert(weaponButton.text == "P2 weapon: Gun", "weapon label: " .. tostring(weaponButton.text))
weaponButton:Activate()
assert(config.AspectSelection.Player2Weapon == "", "weapon: wraps to default")
assert(weaponButton.text == "P2 weapon: Default", "weapon label wraps: " .. tostring(weaponButton.text))

aspectValueButton:Activate()
assert(config.AspectSelection.Player2Aspect == 2 and aspectValueButton.text == "P2 aspect: 2", "aspect 2")
aspectValueButton:Activate()
assert(config.AspectSelection.Player2Aspect == 3 and aspectValueButton.text == "P2 aspect: 3", "aspect 3")
aspectValueButton:Activate()
assert(config.AspectSelection.Player2Aspect == 4 and aspectValueButton.text == "P2 aspect: 4", "aspect 4")
aspectValueButton:Activate()
assert(config.AspectSelection.Player2Aspect == 1 and aspectValueButton.text == "P2 aspect: 1", "aspect wraps to 1")
config.AspectSelection.Player2Aspect = 9
aspectValueButton:Activate()
assert(config.AspectSelection.Player2Aspect == 1, "bad aspect normalizes to 1")

-- ---------- Back and cancel ----------
backButton:Activate()
assert(settings.exitCount == 1, "Back must close the settings screen")
assert(main.exitCount == 0, "Back must not close the main screen")

-- Reopen: new screen shows the current values.
settingsButton:Activate()
assert(#screens == 3, "Settings must reopen after Back")
local settings2 = screens[3]
assert(settings2.reflections.mTextLabelsButton.text == "Labels above players: OFF", "reopened labels text")
assert(settings2.reflections.mPlayer1OutlineButton.text == "P1 outline: OFF", "reopened P1 outline text")
assert(settings2.reflections.mPlayer2OutlineButton.text == "P2 outline: OFF", "reopened P2 outline text")
assert(settings2.reflections.mEnemyScalingButton.text == "Enemy scaling: ON", "reopened scaling text")
assert(settings2.reflections.mEnemyHealthButton.text == "Enemy health: 1.25x", "reopened health text")
assert(settings2.reflections.mEnemyDamageButton.text == "Enemy damage: 1.25x", "reopened damage text")

-- Cancel button closes it as well.
settings2.cancelHandler()
assert(settings2.exitCount == 1, "Cancel must close the settings screen")
settingsButton:Activate()
assert(#screens == 4, "Settings must reopen after Cancel")
screens[4].reflections.mBackButton:Activate()
assert(screens[4].exitCount == 1, "Back on third settings screen")

-- ---------- original controller flow still works ----------
assert(useMouse == true, "P1 should be keyboard in this stub")
mainButton:Activate()
assert(mainButton.textKey == "CoopMenu_P2Press", "controller flow: waiting for P2")
assert(main.reflections.mMessageText.text:find("CoopMenu_KbAndMouse", 1, true), "controller flow: P1 shown")

useMouse = false
useGamepadGlyphs = true
mainButton:Activate()
assert(main.reflections.mMessageText.text:find("Gamepad 0", 1, true), "controller flow: P2 gamepad shown")
mainButton:Activate()
assert(profilesOpened == 1, "controller flow: profiles screen must open")
assert(tempRuntimeData["Gamemode"] == "Coop", "controller flow: gamemode temp data")
local control = tempRuntimeData["TN_Coop:control"]
assert(control and control[1].Device == "Keyboard" and control[2].Device == "Gamepad", "controller flow: selected devices")
assert(control[2].ControllerId == 0, "controller flow: P2 gamepad id")

-- ---------- sjson and localization keys ----------
local function ReadFile(path)
    local f = assert(io.open(path, "r"))
    local data = f:read("*a")
    f:close()
    return data
end

local mainDefs = ReadFile("game/scripts/ControllerSelectionMenuScreen.sjson")
assert(mainDefs:find("SettingsButton = {", 1, true), "main sjson must define SettingsButton")
local settingsDefs = ReadFile("game/scripts/CoopSettingsMenuScreen.sjson")
for _, key in ipairs({
    "TitleText = {",
    "MessageText = {",
    "TextLabelsButton = {",
    "Player1OutlineButton = {",
    "Player2OutlineButton = {",
    "EnemyScalingButton = {",
    "EnemyHealthButton = {",
    "EnemyDamageButton = {",
    "WeaponButton = {",
    "AspectValueButton = {",
    "BackButton = {",
    "CancelButton =",
    "CoopMenu_SettingsTitle",
}) do
    assert(settingsDefs:find(key, 1, true), "settings sjson missing: " .. key)
end

-- Every settings button used in Lua must have a screen definition.
local coopMenuSrc = ReadFile("game/scripts/CoopMenu.lua")
for buttonName in coopMenuSrc:gmatch('AddSettingsButton%("m([%w_]+)"') do
    assert(settingsDefs:find(buttonName .. " = {", 1, true), "settings sjson missing button definition: " .. buttonName)
end

local localization = ReadFile("game/scripts/Localization.sjson")
local _, settingsCount = localization:gsub('Id = "CoopMenu_Settings"', "")
local _, titleCount = localization:gsub('Id = "CoopMenu_SettingsTitle"', "")
assert(settingsCount == 11, "CoopMenu_Settings must exist for all 11 languages, got " .. settingsCount)
assert(titleCount == 11, "CoopMenu_SettingsTitle must exist for all 11 languages, got " .. titleCount)
for _, localizedKey in ipairs({
    "CoopMenu_LabelsAbovePlayers",
    "CoopMenu_P1Outline",
    "CoopMenu_P2Outline",
    "CoopMenu_EnemyScaling",
    "CoopMenu_EnemyHealth",
    "CoopMenu_EnemyDamage",
    "CoopMenu_Weapon",
    "CoopMenu_AspectValue",
    "CoopMenu_Default",
    "CoopMenu_WeaponSword",
    "CoopMenu_WeaponSpear",
    "CoopMenu_WeaponShield",
    "CoopMenu_WeaponBow",
    "CoopMenu_WeaponFist",
    "CoopMenu_WeaponGun",
    "CoopMenu_Aspect",
    "CoopMenu_SafeMode",
    "CoopMenu_On",
    "CoopMenu_Off",
    "CoopMenu_Back",
}) do
    local _, localizedCount = localization:gsub('Id = "' .. localizedKey .. '"', "")
    assert(localizedCount == 11, localizedKey .. " must exist for all 11 languages, got " .. localizedCount)
end

-- ---------- failed settings setup must close the created screen ----------
local originalCreateMenuScreen = CreateMenuScreen
local failNextSettingsSetup = true
CreateMenuScreen = function()
    local screen = originalCreateMenuScreen()
    local loadDefinitions = screen.LoadDefenitions
    screen.LoadDefenitions = function(self, path)
        if failNextSettingsSetup and path == "../Mods/TN_CoopMod/CoopSettingsMenuScreen.sjson" then
            failNextSettingsSetup = false
            error("bad settings definitions", 0)
        end
        return loadDefinitions(self, path)
    end
    return screen
end
local debugMessages = {}
DebugPrint = function(args)
    debugMessages[#debugMessages + 1] = args.Text
end
local screensBeforeFailure = #screens
settingsButton:Activate()
assert(#screens == screensBeforeFailure + 1, "failed setup must create one screen attempt")
local failedScreen = screens[#screens]
assert(failedScreen.exitCount == 1, "failed settings setup must close the created screen")
assert(#debugMessages == 1, "failed settings setup must log once, got " .. #debugMessages)
assert(tostring(debugMessages[1]):find("bad settings definitions", 1, true), "failure log must include the error: " .. tostring(debugMessages[1]))

-- A retry after the failed setup must open a working settings screen.
settingsButton:Activate()
assert(#screens == screensBeforeFailure + 2, "retry must create a new settings screen")
local retryScreen = screens[#screens]
assert(retryScreen.exitCount == 0, "retry settings screen must stay open")
assert(retryScreen.reflections.mBackButton ~= nil, "retry settings screen must be complete")
retryScreen.reflections.mBackButton:Activate()
assert(retryScreen.exitCount == 1, "retry settings screen must close with Back")
CreateMenuScreen = originalCreateMenuScreen

-- ---------- config hardening: bad values clamp with one log line each ----------
debugMessages = {}
config.EnemyScaling = {
    Enabled = "yes",
    EnemyHealthMultiplier = 0,
    EnemyDamageMultiplier = -3,
}
-- trigger validation by opening settings
local screensBeforeBad = #screens
settingsButton:Activate()
assert(#screens == screensBeforeBad + 1, "settings opens for bad config")
-- find clamped values
assert(config.EnemyScaling.Enabled == false, "bad Enabled clamped to false")
assert(config.EnemyScaling.EnemyHealthMultiplier == 1.0, "bad health clamped to 1.0")
assert(config.EnemyScaling.EnemyDamageMultiplier == 1.0, "bad damage clamped to 1.0")
local badLogs = 0
for _, m in ipairs(debugMessages) do
    if tostring(m):find("bad config value", 1, true) then badLogs = badLogs + 1 end
end
assert(badLogs >= 3, "one log line per bad value, got " .. badLogs)

-- close the extra settings screen
screens[#screens]:ExitScreen()

-- ---------- config file exists and is non-empty ----------
local cf = assert(io.open("game/scripts/config.lua", "r"))
local cdata = cf:read("*a")
cf:close()
assert(#cdata > 0, "config.lua must be non-empty")

-- ---------- reload comparison: two loads are equal ----------
local c1 = H.load("game/scripts/config.lua")
local c2 = H.load("game/scripts/config.lua")
assert(c1.LootDelivery == c2.LootDelivery, "reload: LootDelivery stable")
assert(c1.EnemyScaling.EnemyHealthMultiplier == c2.EnemyScaling.EnemyHealthMultiplier, "reload: health multiplier stable")
assert(c1.Debug.LogHookErrors == c2.Debug.LogHookErrors, "reload: debug flag stable")

print("CoopMenu settings tests: all cases passed")
