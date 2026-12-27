-- Pure helper for revive-on-room-clear.

---@class ReviveOnClear
local ReviveOnClear = {}

function ReviveOnClear.ClampHealthShare(value)
    local n = tonumber(value)
    local bad = false
    if n == nil then
        n = 50
        bad = true
    elseif n < 10 then
        n = 10
        bad = true
    elseif n > 100 then
        n = 100
        bad = true
    end
    if bad and type(DebugPrint) == "function" then
        DebugPrint { Text = "COOP: bad ReviveOnClear health share, clamped to " .. tostring(n) }
    end
    return n
end

-- Plan who revives. Returns list of { playerId, healthShare }.
-- deadPlayerIds: list of dead player ids.
-- roomCleared: whether the room was cleared.
-- config: { Enabled, HealthShare }.
-- totalPlayers: total player count (default 2).
function ReviveOnClear.Plan(deadPlayerIds, roomCleared, config, totalPlayers)
    local out = {}
    if not roomCleared then
        return out
    end
    if type(config) ~= "table" or config.Enabled ~= true then
        return out
    end
    totalPlayers = tonumber(totalPlayers) or 2
    deadPlayerIds = deadPlayerIds or {}
    if #deadPlayerIds == 0 then
        return out
    end
    -- If everyone is dead, nobody cleared the room; do nothing.
    if #deadPlayerIds >= totalPlayers then
        return out
    end
    local share = ReviveOnClear.ClampHealthShare(config.HealthShare)
    for _, pid in ipairs(deadPlayerIds) do
        out[#out + 1] = { playerId = pid, healthShare = share }
    end
    return out
end

return ReviveOnClear