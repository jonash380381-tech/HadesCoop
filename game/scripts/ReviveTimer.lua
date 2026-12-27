-- Pure helper for revive timer.

---@class ReviveTimer
local ReviveTimer = {}

function ReviveTimer.IsValidSeconds(value)
    local n = tonumber(value)
    if n == nil then
        return false
    end
    return n >= 1 and n <= 60
end

function ReviveTimer.ClampConfig(config)
    if type(config) ~= "table" then
        config = {}
    end
    if type(config.Enabled) ~= "boolean" then
        config.Enabled = false
    end
    if not ReviveTimer.IsValidSeconds(config.Seconds) then
        config.Seconds = 5
    else
        config.Seconds = tonumber(config.Seconds)
    end
    return config
end

function ReviveTimer.New()
    return { DeadAt = nil, ReviveAfter = 5, Revived = false }
end

function ReviveTimer.Start(state, now, seconds)
    if type(state) ~= "table" then
        return
    end
    state.DeadAt = now
    state.ReviveAfter = (seconds and ReviveTimer.IsValidSeconds(seconds)) and tonumber(seconds) or state.ReviveAfter or 5
    state.Revived = false
end

function ReviveTimer.ShouldRevive(state, now)
    if type(state) ~= "table" or state.DeadAt == nil or state.Revived then
        return false
    end
    return (now - state.DeadAt) >= state.ReviveAfter
end

function ReviveTimer.MarkRevived(state)
    if type(state) == "table" then
        state.Revived = true
    end
end

function ReviveTimer.Reset(state)
    if type(state) == "table" then
        state.DeadAt = nil
        state.Revived = false
    end
end

return ReviveTimer