-- Safe mode turns all optional features off.

---@class SafeMode
local SafeMode = {}

local OPTIONAL = { "EnemyScaling", "EnemyScalingPresets", "ReviveTimer", "ReviveOnClear", "SharedHealthPool", "KeepsakeSelection" }

function SafeMode.Apply(config)
    if type(config) ~= "table" then
        return
    end
    if config.SafeMode ~= true then
        return
    end
    for _, name in ipairs(OPTIONAL) do
        if type(config[name]) == "table" then
            config[name].Enabled = false
        end
    end
end

function SafeMode.IsActive(config)
    return type(config) == "table" and config.SafeMode == true
end

return SafeMode