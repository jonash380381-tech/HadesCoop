-- Pure helper for per-player aspect/weapon selection.

---@class AspectSelection
local AspectSelection = {}

local MAX_ASPECT = 4

local function isEnabledForPlayer2(config, playerId)
    return type(config) == "table" and config.Enabled == true and playerId == 2
end

local function isAllowed(name, allowed)
    if type(allowed) ~= "table" then
        return false
    end
    for _, weapon in ipairs(allowed) do
        if weapon == name then
            return true
        end
    end
    return false
end

function AspectSelection.GetWeapon(config, playerId, allowed)
    if not isEnabledForPlayer2(config, playerId) then
        return nil
    end
    local name = config.Player2Weapon
    if type(name) ~= "string" or #name == 0 or not isAllowed(name, allowed) then
        return nil
    end
    return name
end

function AspectSelection.GetAspect(config, playerId)
    if not isEnabledForPlayer2(config, playerId) then
        return 1
    end
    local n = tonumber(config.Player2Aspect)
    if n == nil or n ~= n or n < 1 then
        return 1
    end
    return math.min(math.floor(n), MAX_ASPECT)
end

return AspectSelection