-- Dumps the active config for debugging.

---@class ConfigDump
local ConfigDump = {}

local DEFAULTS = {
    LootDelivery = "RoomDuplicated",
    RoomDuplicatedDelivery = { DuplicateChaosBoon = false },
    EnemyScaling = { Enabled = false, EnemyHealthMultiplier = 1.0, EnemyDamageMultiplier = 1.0 },
    Player1HasOutline = true,
    Player1Outline = { R = 0, G = 0, B = 200, Opacity = 0.6, Thickness = 2, Threshold = 0.6 },
    Player2HasOutline = true,
    Player2Outline = { R = 0, G = 200, B = 0, Opacity = 0.6, Thickness = 2, Threshold = 0.6 },
    EnemyScalingPresets = { Enabled = false, Preset = "Normal" },
    ReviveTimer = { Enabled = false, Seconds = 5 },
    ReviveOnClear = { Enabled = false, HealthShare = 50 },
    SharedHealthPool = { Enabled = false },
    KeepsakeSelection = { Enabled = false, Player2Keepsake = "" },
    TextAbovePlayersEnabled = false,
    TextAbovePlayersParams = { OffsetX = 0, OffsetY = -150, FontSize = 28 },
    SafeMode = false,
    Debug = { OneHit = false, P1GodMode = false, P2GodMode = false, LogHookErrors = false, TwoPlayerLog = false },
}

function ConfigDump.Defaults()
    return DEFAULTS
end

function ConfigDump.Dump(config, debugOn)
    if not debugOn then
        return nil
    end
    if type(config) ~= "table" then
        return nil
    end
    local lines = {}
    local function walk(prefix, c, d)
        if type(c) ~= "table" then
            lines[#lines + 1] = prefix .. " = " .. tostring(c) .. " (default: " .. tostring(d) .. ")"
            return
        end
        for k, v in pairs(c) do
            local key = (prefix == "" and tostring(k)) or (prefix .. "." .. tostring(k))
            local dv = (type(d) == "table") and d[k] or nil
            walk(key, v, dv)
        end
    end
    walk("", config, DEFAULTS)
    return lines
end

return ConfigDump