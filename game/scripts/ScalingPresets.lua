-- Pure helper for enemy scaling presets.

---@class ScalingPresets
local ScalingPresets = {}

ScalingPresets.ORDER = { "Easy", "Normal", "Hard" }

ScalingPresets.PRESETS = {
    Easy = { HealthMultiplier = 0.75, DamageMultiplier = 0.75 },
    Normal = { HealthMultiplier = 1.0, DamageMultiplier = 1.0 },
    Hard = { HealthMultiplier = 1.5, DamageMultiplier = 1.5 },
}

function ScalingPresets.IsValidPreset(name)
    return type(name) == "string" and ScalingPresets.PRESETS[name] ~= nil
end

function ScalingPresets.GetPreset(name)
    if not ScalingPresets.IsValidPreset(name) then
        name = "Normal"
    end
    return ScalingPresets.PRESETS[name]
end

function ScalingPresets.CyclePreset(current)
    if not ScalingPresets.IsValidPreset(current) then
        current = "Normal"
    end
    for i, name in ipairs(ScalingPresets.ORDER) do
        if name == current then
            local nextIndex = i + 1
            if nextIndex > #ScalingPresets.ORDER then
                nextIndex = 1
            end
            return ScalingPresets.ORDER[nextIndex]
        end
    end
    return "Normal"
end

function ScalingPresets.ApplyPreset(scalingConfig, presetConfig)
    if type(scalingConfig) ~= "table" then
        return false
    end
    presetConfig = ScalingPresets.ClampConfig(presetConfig)
    if not presetConfig.Enabled then
        return false
    end
    local preset = ScalingPresets.GetPreset(presetConfig.Preset)
    scalingConfig.Enabled = true
    scalingConfig.EnemyHealthMultiplier = preset.HealthMultiplier
    scalingConfig.EnemyDamageMultiplier = preset.DamageMultiplier
    return true
end

function ScalingPresets.ClampConfig(config)
    if type(config) ~= "table" then
        config = {}
    end
    if type(config.Enabled) ~= "boolean" then
        config.Enabled = false
    end
    if not ScalingPresets.IsValidPreset(config.Preset) then
        config.Preset = "Normal"
    end
    return config
end

return ScalingPresets