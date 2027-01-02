--
-- Copyright (c) Uladzislau Nikalayevich <thenormalnij@gmail.com>. All rights reserved.
-- Licensed under the MIT license. See LICENSE file in the project root for details.
--

---@type CoopModConfig
local Config = ModRequire "config.lua"
---@type ScalingUtils
local ScalingUtils = ModRequire "ScalingUtils.lua"
---@type NumberFormat
local NumberFormat = ModRequire "NumberFormat.lua"
---@type ScalingPresets
local ScalingPresets = ModRequire "ScalingPresets.lua"
---@type ReviveTimer
local ReviveTimer = ModRequire "ReviveTimer.lua"
---@type SharedHealthPool
local SharedHealthPool = ModRequire "SharedHealthPool.lua"
---@type KeepsakeSelection
local KeepsakeSelection = ModRequire "KeepsakeSelection.lua"
---@type AspectSelection
local AspectSelection = ModRequire "AspectSelection.lua"
local SafeMode = ModRequire "SafeMode.lua"
local ConfigDump = ModRequire "ConfigDump.lua"
---@type MenuSections
local MenuSections = ModRequire "MenuSections.lua"
---@type ConfigStore
local ConfigStore = ModRequire "ConfigStore.lua"

local savedConfig = ConfigStore.Load(ConfigStore.DefaultPath())
if savedConfig then
    ConfigStore.Apply(Config, savedConfig)
end

local ENEMY_MULTIPLIER_OPTIONS = { 1.0, 1.25, 1.5, 2.0 }
local DEFAULT_WEAPONS = {
    { id = "SwordWeapon", key = "CoopMenu_WeaponSword" },
    { id = "SpearWeapon", key = "CoopMenu_WeaponSpear" },
    { id = "ShieldWeapon", key = "CoopMenu_WeaponShield" },
    { id = "BowWeapon", key = "CoopMenu_WeaponBow" },
    { id = "FistWeapon", key = "CoopMenu_WeaponFist" },
    { id = "GunWeapon", key = "CoopMenu_WeaponGun" },
}
local ASPECT_COUNT = 4
local MAIN_SCREEN_DEFINITIONS = "../Mods/TN_CoopMod/ControllerSelectionMenuScreen.sjson"
local SETTINGS_SCREEN_DEFINITIONS = "../Mods/TN_CoopMod/CoopSettingsMenuScreen.sjson"

local SelectedGuiControl = {}

local function GetCurrentControl()
    local isMouseVisible = GetConfigOptionValue { Name = "UseMouse" } or
        not GetConfigOptionValue { Name = "UseGamepadGlyphs" }

    if isMouseVisible then
        return
        {
            Device = "Keyboard",
            ControllerId = -1,
        }
    else
        return
        {
            Device = "Gamepad",
            ControllerId = CoopGetPlayerGamepad(1),
        }
    end
end

local function TostringPlayerConfiguration(playerId)
    if SelectedGuiControl[playerId].Device == "Keyboard" then
        return GetDisplayName { Text = "CoopMenu_KbAndMouse" }
    else
        local index = SelectedGuiControl[playerId].ControllerId
        --return "Gamepad " .. index .. " - " .. CoopGetGamepadName(index)
        return GetDisplayName { Text = "CoopMenu_Gamepad", Param =  index }
    end
end

local function OnOff(value)
    if value then
        return GetDisplayName { Text = "CoopMenu_On" }
    end
    return GetDisplayName { Text = "CoopMenu_Off" }
end

local function GetWeaponLabel(value)
    if type(value) ~= "string" or value == "" then
        return GetDisplayName { Text = "CoopMenu_Default" }
    end
    for _, weapon in ipairs(DEFAULT_WEAPONS) do
        if weapon.id == value then
            return GetDisplayName { Text = weapon.key }
        end
    end
    return value
end

local function FormatMultiplier(value)
    if not ScalingUtils.IsValidMultiplier(value) then
        value = 1.0
    end
    return NumberFormat.FormatMultiplier(value, Language)
end

local function NextMultiplier(current)
    current = tonumber(current) or 1.0
    for _, option in ipairs(ENEMY_MULTIPLIER_OPTIONS) do
        if option > current + 0.0001 then
            return option
        end
    end
    return ENEMY_MULTIPLIER_OPTIONS[1]
end

local function GetWeaponOptions()
    if type(WeaponSets) == "table" and type(WeaponSets.HeroMeleeWeapons) == "table" and #WeaponSets.HeroMeleeWeapons > 0 then
        return WeaponSets.HeroMeleeWeapons
    end
    local out = {}
    for i, weapon in ipairs(DEFAULT_WEAPONS) do
        out[i] = weapon.id
    end
    return out
end

local function NextWeapon(current)
    local options = GetWeaponOptions()
    if type(current) ~= "string" or current == "" then
        return options[1]
    end
    for i, weapon in ipairs(options) do
        if weapon == current then
            return options[i + 1] or ""
        end
    end
    return options[1]
end

local function NextAspect(current)
    current = tonumber(current) or 1
    if current < 1 or current > ASPECT_COUNT then
        return 1
    end
    return (math.floor(current) % ASPECT_COUNT) + 1
end

local function GetEnemyScalingConfig()
    if type(Config.EnemyScaling) ~= "table" then
        if type(DebugPrint) == "function" then
            DebugPrint { Text = "COOP: bad config value EnemyScaling, reset to defaults" }
        end
        Config.EnemyScaling = {}
    end

    local scaling = Config.EnemyScaling
    if type(scaling.Enabled) ~= "boolean" then
        if type(DebugPrint) == "function" then
            DebugPrint { Text = "COOP: bad config value EnemyScaling.Enabled, reset to false" }
        end
        scaling.Enabled = false
    end
    if not ScalingUtils.IsValidMultiplier(scaling.EnemyHealthMultiplier) then
        if type(DebugPrint) == "function" then
            DebugPrint { Text = "COOP: bad config value EnemyScaling.EnemyHealthMultiplier, reset to 1.0" }
        end
        scaling.EnemyHealthMultiplier = 1.0
    end
    if not ScalingUtils.IsValidMultiplier(scaling.EnemyDamageMultiplier) then
        if type(DebugPrint) == "function" then
            DebugPrint { Text = "COOP: bad config value EnemyScaling.EnemyDamageMultiplier, reset to 1.0" }
        end
        scaling.EnemyDamageMultiplier = 1.0
    end
    return scaling
end

local function GetEnemyScalingPresetConfig()
    if type(Config.EnemyScalingPresets) ~= "table" then
        if type(DebugPrint) == "function" then
            DebugPrint { Text = "COOP: bad config value EnemyScalingPresets, reset to defaults" }
        end
        Config.EnemyScalingPresets = {}
    end
    return ScalingPresets.ClampConfig(Config.EnemyScalingPresets)
end

local function GetReviveTimerConfig()
    if type(Config.ReviveTimer) ~= "table" then
        if type(DebugPrint) == "function" then
            DebugPrint { Text = "COOP: bad config value ReviveTimer, reset to defaults" }
        end
        Config.ReviveTimer = {}
    end
    local cfg = Config.ReviveTimer
    if type(cfg.Enabled) ~= "boolean" then
        if type(DebugPrint) == "function" then
            DebugPrint { Text = "COOP: bad config value ReviveTimer.Enabled, reset to false" }
        end
        cfg.Enabled = false
    end
    if not ReviveTimer.IsValidSeconds(cfg.Seconds) then
        if type(DebugPrint) == "function" then
            DebugPrint { Text = "COOP: bad config value ReviveTimer.Seconds, reset to 5" }
        end
        cfg.Seconds = 5
    else
        cfg.Seconds = tonumber(cfg.Seconds)
    end
    return cfg
end

local function GetSharedHealthPoolConfig()
    if type(Config.SharedHealthPool) ~= "table" then
        if type(DebugPrint) == "function" then
            DebugPrint { Text = "COOP: bad config value SharedHealthPool, reset to defaults" }
        end
        Config.SharedHealthPool = {}
    end
    return SharedHealthPool.ClampConfig(Config.SharedHealthPool)
end

local function GetKeepsakeSelectionConfig()
    if type(Config.KeepsakeSelection) ~= "table" then
        if type(DebugPrint) == "function" then
            DebugPrint { Text = "COOP: bad config value KeepsakeSelection, reset to defaults" }
        end
        Config.KeepsakeSelection = {}
    end
    local cfg = Config.KeepsakeSelection
    if type(cfg.Enabled) ~= "boolean" then
        if type(DebugPrint) == "function" then
            DebugPrint { Text = "COOP: bad config value KeepsakeSelection.Enabled, reset to false" }
        end
        cfg.Enabled = false
    end
    if type(cfg.Player2Keepsake) ~= "string" then
        if type(DebugPrint) == "function" then
            DebugPrint { Text = "COOP: bad config value KeepsakeSelection.Player2Keepsake, reset to empty" }
        end
        cfg.Player2Keepsake = ""
    end
    return cfg
end

local function GetAspectSelectionConfig()
    if type(Config.AspectSelection) ~= "table" then
        if type(DebugPrint) == "function" then
            DebugPrint { Text = "COOP: bad config value AspectSelection, reset to defaults" }
        end
        Config.AspectSelection = {}
    end
    local cfg = Config.AspectSelection
    if type(cfg.Enabled) ~= "boolean" then
        if type(DebugPrint) == "function" then
            DebugPrint { Text = "COOP: bad config value AspectSelection.Enabled, reset to false" }
        end
        cfg.Enabled = false
    end
    if type(cfg.Player2Weapon) ~= "string" then
        if type(DebugPrint) == "function" then
            DebugPrint { Text = "COOP: bad config value AspectSelection.Player2Weapon, reset to empty" }
        end
        cfg.Player2Weapon = ""
    end
    if type(cfg.Player2Aspect) ~= "number" then
        if type(DebugPrint) == "function" then
            DebugPrint { Text = "COOP: bad config value AspectSelection.Player2Aspect, reset to 1" }
        end
        cfg.Player2Aspect = 1
    end
    return cfg
end

local function GetReviveOnClearConfig()
    if type(Config.ReviveOnClear) ~= "table" then
        if type(DebugPrint) == "function" then
            DebugPrint { Text = "COOP: bad config value ReviveOnClear, reset to defaults" }
        end
        Config.ReviveOnClear = {}
    end
    local cfg = Config.ReviveOnClear
    if type(cfg.Enabled) ~= "boolean" then
        if type(DebugPrint) == "function" then
            DebugPrint { Text = "COOP: bad config value ReviveOnClear.Enabled, reset to false" }
        end
        cfg.Enabled = false
    end
    if type(cfg.HealthShare) ~= "number" then
        if type(DebugPrint) == "function" then
            DebugPrint { Text = "COOP: bad config value ReviveOnClear.HealthShare, reset to 50" }
        end
        cfg.HealthShare = 50
    end
    return cfg
end

local MENU_STATE = {
    START = 0;
    PLAYER_ONE_SELECTED = 1,
    PLAYER_TWO_SELECTED = 2,
    INVALID_STATE_SECOND_KEYBOARD = 3,
    INVALID_STATE_SAME_DEVICE = 4,
}

local CURRENT_MENU_STATE

local START_BUTTON_MESSAGES = {
    "CoopMenu_StartMsg1",
    "CoopMenu_StartMsg2",
    "CoopMenu_StartMsg3",
    "CoopMenu_StartMsg4",
    "CoopMenu_StartMsg5",
    "CoopMenu_StartMsg6",
    "CoopMenu_StartMsg7",
    "CoopMenu_StartMsg8",
    "CoopMenu_StartMsg9",
    "CoopMenu_StartMsg10",
    "CoopMenu_StartMsg11",
    "CoopMenu_StartMsg12",
    "CoopMenu_StartMsg13",
    "CoopMenu_StartMsg14"
}

MainMenuAPIAddGamemode("Coop", function(name)
    SelectedGuiControl = {}

    local menu = CreateMenuScreen()
    menu:CreateBack(0.8)
    menu:CreateBackground("")
    menu:CreateTitleText()
    menu:SetLowerInputBlock(true)

    menu:CreateCancelButton(function()
        SetTempRuntimeData("Gamemode", nil)
        menu:ExitScreen()
    end)

    local message = CreateGUIComponentTextBox(menu)

    menu:AddReflection("mMessageText", message)

    local btn = CreateGUIComponentButton(menu)

    local settingsMenu = nil

    local function OpenSettings()
        if settingsMenu then
            return
        end

        local pendingScreen = nil
        local ok, result = pcall(function()
            local screen = CreateMenuScreen()
            pendingScreen = screen
            if not screen then
                return nil
            end

            screen:CreateBack(0.8)
            screen:CreateBackground("")
            screen:CreateTitleText()
            screen:SetLowerInputBlock(true)

            local closed = false
            local function CloseSettings()
                if closed then
                    return
                end
                closed = true
                if settingsMenu == screen then
                    settingsMenu = nil
                end
                screen:ExitScreen()
            end

            screen:CreateCancelButton(CloseSettings)

            local infoText = CreateGUIComponentTextBox(screen)
            screen:AddReflection("mMessageText", infoText)

            local buttons = {}
            local RefreshSettings
            local CommitSettings

            local function AddSettingsButton(reflectionName, onClick)
                local button = CreateGUIComponentButton(screen)
                if not button then
                    return nil
                end
                screen:AddReflection(reflectionName, button)
                if button.AddActivationHandler then
                    button:AddActivationHandler(onClick)
                end
                return button
            end

            buttons.SafeMode = AddSettingsButton("mSafeModeButton", function()
                Config.SafeMode = not Config.SafeMode
                SafeMode.Apply(Config)
                CommitSettings()
                if Config.Debug and Config.Debug.TwoPlayerLog then
                    local lines = ConfigDump.Dump(Config, true)
                    if lines then
                        for _, line in ipairs(lines) do
                            if type(DebugPrint) == "function" then DebugPrint { Text = line } end
                        end
                    end
                end
            end)
            buttons.TextLabels = AddSettingsButton("mTextLabelsButton", function()
                Config.TextAbovePlayersEnabled = not Config.TextAbovePlayersEnabled
                if type(DebugPrint) == "function" then DebugPrint { Text = "COOP: TextAbovePlayersEnabled = " .. tostring(Config.TextAbovePlayersEnabled) } end
                CommitSettings()
            end)
            buttons.Player1Outline = AddSettingsButton("mPlayer1OutlineButton", function()
                Config.Player1HasOutline = not Config.Player1HasOutline
                if type(DebugPrint) == "function" then DebugPrint { Text = "COOP: Player1HasOutline = " .. tostring(Config.Player1HasOutline) } end
                CommitSettings()
            end)
            buttons.Player2Outline = AddSettingsButton("mPlayer2OutlineButton", function()
                Config.Player2HasOutline = not Config.Player2HasOutline
                if type(DebugPrint) == "function" then DebugPrint { Text = "COOP: Player2HasOutline = " .. tostring(Config.Player2HasOutline) } end
                CommitSettings()
            end)
            buttons.EnemyScaling = AddSettingsButton("mEnemyScalingButton", function()
                local scaling = GetEnemyScalingConfig()
                scaling.Enabled = not scaling.Enabled
                if type(DebugPrint) == "function" then DebugPrint { Text = "COOP: EnemyScaling.Enabled = " .. tostring(scaling.Enabled) } end
                CommitSettings()
            end)
            buttons.EnemyHealth = AddSettingsButton("mEnemyHealthButton", function()
                local scaling = GetEnemyScalingConfig()
                scaling.EnemyHealthMultiplier = NextMultiplier(scaling.EnemyHealthMultiplier)
                CommitSettings()
            end)
            buttons.EnemyDamage = AddSettingsButton("mEnemyDamageButton", function()
                local scaling = GetEnemyScalingConfig()
                scaling.EnemyDamageMultiplier = NextMultiplier(scaling.EnemyDamageMultiplier)
                CommitSettings()
            end)
            buttons.EnemyPreset = AddSettingsButton("mEnemyPresetButton", function()
                local presetConfig = GetEnemyScalingPresetConfig()
                presetConfig.Enabled = true
                presetConfig.Preset = ScalingPresets.CyclePreset(presetConfig.Preset)
                ScalingPresets.ApplyPreset(GetEnemyScalingConfig(), presetConfig)
                CommitSettings()
            end)
            buttons.ReviveTimer = AddSettingsButton("mReviveTimerButton", function()
                local rtConfig = GetReviveTimerConfig()
                rtConfig.Enabled = not rtConfig.Enabled
                CommitSettings()
            end)
            buttons.SharedHealth = AddSettingsButton("mSharedHealthButton", function()
                local shConfig = GetSharedHealthPoolConfig()
                shConfig.Enabled = not shConfig.Enabled
                CommitSettings()
            end)
            buttons.Keepsake = AddSettingsButton("mKeepsakeButton", function()
                local kConfig = GetKeepsakeSelectionConfig()
                kConfig.Enabled = not kConfig.Enabled
                CommitSettings()
            end)
            buttons.Aspect = AddSettingsButton("mAspectButton", function()
                local aConfig = GetAspectSelectionConfig()
                aConfig.Enabled = not aConfig.Enabled
                CommitSettings()
            end)
            buttons.Weapon = AddSettingsButton("mWeaponButton", function()
                local aConfig = GetAspectSelectionConfig()
                aConfig.Player2Weapon = NextWeapon(aConfig.Player2Weapon)
                CommitSettings()
            end)
            buttons.AspectValue = AddSettingsButton("mAspectValueButton", function()
                local aConfig = GetAspectSelectionConfig()
                aConfig.Player2Aspect = NextAspect(aConfig.Player2Aspect)
                CommitSettings()
            end)
            buttons.ReviveOnClear = AddSettingsButton("mReviveOnClearButton", function()
                local rocConfig = GetReviveOnClearConfig()
                rocConfig.Enabled = not rocConfig.Enabled
                CommitSettings()
            end)
            buttons.Back = AddSettingsButton("mBackButton", CloseSettings)

            screen:LoadDefenitions(SETTINGS_SCREEN_DEFINITIONS)

            CommitSettings = function()
                local ok, err = ConfigStore.Save(Config, ConfigStore.DefaultPath())
                if not ok and type(DebugPrint) == "function" then
                    DebugPrint { Text = "COOP: could not save user config: " .. tostring(err) }
                end
                RefreshSettings()
            end

            RefreshSettings = function()
                local scaling = GetEnemyScalingConfig()
                local aspectConfig = GetAspectSelectionConfig()
                local lootMode = tostring(Config.LootDelivery or "Shared")

                if infoText and infoText.SetText then
                    infoText:SetText(GetDisplayName { Text = "CoopMenu_LootMode" } .. ": " .. lootMode .. " " .. GetDisplayName { Text = "CoopMenu_SetInConfig" } .. "\n" .. GetDisplayName { Text = "CoopMenu_ChangesNextRun" })
                end

                local labels = {
                    { button = buttons.SafeMode, text = GetDisplayName { Text = "CoopMenu_SafeMode" } .. ": " .. OnOff(Config.SafeMode) },
                    { button = buttons.TextLabels, text = GetDisplayName { Text = "CoopMenu_LabelsAbovePlayers" } .. ": " .. OnOff(Config.TextAbovePlayersEnabled) },
                    { button = buttons.Player1Outline, text = GetDisplayName { Text = "CoopMenu_P1Outline" } .. ": " .. OnOff(Config.Player1HasOutline) },
                    { button = buttons.Player2Outline, text = GetDisplayName { Text = "CoopMenu_P2Outline" } .. ": " .. OnOff(Config.Player2HasOutline) },
                    { button = buttons.EnemyScaling, text = GetDisplayName { Text = "CoopMenu_EnemyScaling" } .. ": " .. OnOff(scaling.Enabled) },
                    { button = buttons.EnemyHealth, text = GetDisplayName { Text = "CoopMenu_EnemyHealth" } .. ": " .. FormatMultiplier(scaling.EnemyHealthMultiplier) },
                    { button = buttons.EnemyDamage, text = GetDisplayName { Text = "CoopMenu_EnemyDamage" } .. ": " .. FormatMultiplier(scaling.EnemyDamageMultiplier) },
                    { button = buttons.EnemyPreset, text = GetDisplayName { Text = "CoopMenu_EnemyPreset" } .. ": " .. GetEnemyScalingPresetConfig().Preset .. " " .. OnOff(GetEnemyScalingPresetConfig().Enabled) },
                    { button = buttons.ReviveTimer, text = GetDisplayName { Text = "CoopMenu_ReviveTimer" } .. ": " .. OnOff(GetReviveTimerConfig().Enabled) },
                    { button = buttons.SharedHealth, text = GetDisplayName { Text = "CoopMenu_SharedHealth" } .. ": " .. OnOff(GetSharedHealthPoolConfig().Enabled) },
                    { button = buttons.Keepsake, text = GetDisplayName { Text = "CoopMenu_Keepsake" } .. ": " .. OnOff(GetKeepsakeSelectionConfig().Enabled) },
                    { button = buttons.Aspect, text = GetDisplayName { Text = "CoopMenu_Aspect" } .. ": " .. OnOff(aspectConfig.Enabled) },
                    { button = buttons.Weapon, text = GetDisplayName { Text = "CoopMenu_Weapon" } .. ": " .. GetWeaponLabel(aspectConfig.Player2Weapon) },
                    { button = buttons.AspectValue, text = GetDisplayName { Text = "CoopMenu_AspectValue" } .. ": " .. tostring(aspectConfig.Player2Aspect) },
                    { button = buttons.ReviveOnClear, text = GetDisplayName { Text = "CoopMenu_ReviveOnClear" } .. ": " .. OnOff(GetReviveOnClearConfig().Enabled) },
                    { button = buttons.Back, text = GetDisplayName { Text = "CoopMenu_Back" } },
                }
                for _, entry in ipairs(labels) do
                    if entry.button and entry.button.SetText then
                        entry.button:SetText(entry.text)
                    end
                end
            end

            RefreshSettings()
            return screen
        end)

        if ok then
            settingsMenu = result
        else
            if pendingScreen and pendingScreen.ExitScreen then
                pcall(pendingScreen.ExitScreen, pendingScreen)
            end
            if type(DebugPrint) == "function" then
                DebugPrint { Text = GetDisplayName { Text = "CoopMenu_SettingsError" } .. tostring(result) }
            end
        end
    end

    local settingsButton = CreateGUIComponentButton(menu)
    if settingsButton then
        menu:AddReflection("mSettingsButton", settingsButton)
        if settingsButton.SetTextLocalizationKey then
            settingsButton:SetTextLocalizationKey("CoopMenu_Settings")
        end
        if settingsButton.AddActivationHandler then
            settingsButton:AddActivationHandler(OpenSettings)
        end
    end

    local function SetStage(state)
        CURRENT_MENU_STATE = state

        if state == MENU_STATE.START then
            message:SetTextLocalizationKey("CoopMenu_StartMessage")
            btn:SetTextLocalizationKey("CoopMenu_P1Press")
        elseif state == MENU_STATE.PLAYER_ONE_SELECTED then
            local template = GetDisplayName { Text = "CoopMenu_PlayerController" }
            local text = string.gsub(template, "%$(%w+)", { PlayerIndex = 1, Controller = TostringPlayerConfiguration(1) })

            message:SetText(text)
            btn:SetTextLocalizationKey("CoopMenu_P2Press")
        elseif state == MENU_STATE.PLAYER_TWO_SELECTED then
            local template = GetDisplayName { Text = "CoopMenu_PlayerController" }
            local text = string.gsub(template, "%$(%w+)", { PlayerIndex = 1, Controller = TostringPlayerConfiguration(1) })
            local text2 = string.gsub(template, "%$(%w+)", { PlayerIndex = 2, Controller = TostringPlayerConfiguration(2) })

            message:SetText(text .. "\n" .. text2)
            btn:SetText(GetDisplayName { Text = START_BUTTON_MESSAGES[math.random(1, #START_BUTTON_MESSAGES)] })
        elseif state == MENU_STATE.INVALID_STATE_SECOND_KEYBOARD then
            message:SetTextLocalizationKey("CoopMenu_ErrP1KBOnly")
            btn:SetTextLocalizationKey("CoopMenu_Again")
        elseif state == MENU_STATE.INVALID_STATE_SAME_DEVICE then
            message:SetTextLocalizationKey("CoopMenu_ErrDeviceCollision")
            btn:SetTextLocalizationKey("CoopMenu_Again")
        else
            message:SetText(GetDisplayName { Text = "CoopMenu_MissingError" })
            btn:SetTextLocalizationKey("CoopMenu_Again")
        end
    end

    SetStage(MENU_STATE.START)

    btn:AddActivationHandler(function()
        if CURRENT_MENU_STATE == MENU_STATE.START then
            SelectedGuiControl[1] = GetCurrentControl()
            SetStage(MENU_STATE.PLAYER_ONE_SELECTED)
        elseif CURRENT_MENU_STATE == MENU_STATE.PLAYER_ONE_SELECTED then
            SelectedGuiControl[2] = GetCurrentControl()

            if SelectedGuiControl[2].Device == "Keyboard" then
                SetStage(MENU_STATE.INVALID_STATE_SECOND_KEYBOARD)
            elseif SelectedGuiControl[1].Device == "Gamepad" and SelectedGuiControl[1].ControllerId == SelectedGuiControl[2].ControllerId then
                SetStage(MENU_STATE.INVALID_STATE_SAME_DEVICE)
            else
                SetStage(MENU_STATE.PLAYER_TWO_SELECTED)
            end
        elseif CURRENT_MENU_STATE == MENU_STATE.PLAYER_TWO_SELECTED then
            SetTempRuntimeData("Gamemode", name)
            SetTempRuntimeData("TN_Coop:control", SelectedGuiControl)
            MainMenuOpenProfiles()
        else
            SetStage(MENU_STATE.START)
        end
    end)

    menu:AddReflection("mControllerPress", btn)

    menu:LoadDefenitions(MAIN_SCREEN_DEFINITIONS)
end)
