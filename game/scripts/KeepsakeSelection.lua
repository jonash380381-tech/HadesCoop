-- Pure helper for per-player keepsake selection.

---@class KeepsakeSelection
local KeepsakeSelection = {}

function KeepsakeSelection.ClampConfig(config)
    if type(config) ~= "table" then
        config = {}
    end
    if type(config.Enabled) ~= "boolean" then
        config.Enabled = false
    end
    if type(config.Player2Keepsake) ~= "string" then
        config.Player2Keepsake = ""
    end
    return config
end

function KeepsakeSelection.IsValidKeepsake(name)
    return type(name) == "string" and #name > 0
end

function KeepsakeSelection.GetKeepsake(config, playerId)
    config = KeepsakeSelection.ClampConfig(config)
    if not config.Enabled then
        return nil
    end
    if playerId == 2 and KeepsakeSelection.IsValidKeepsake(config.Player2Keepsake) then
        return config.Player2Keepsake
    end
    return nil
end

return KeepsakeSelection