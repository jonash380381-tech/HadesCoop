--
-- Copyright (c) Uladzislau Nikalayevich <thenormalnij@gmail.com>. All rights reserved.
-- Licensed under the MIT license. See LICENSE file in the project root for details.
--

---@class ScalingUtils
local ScalingUtils = {}

--- Returns true when value is a finite number greater than 0.
---@param value any
---@return boolean
function ScalingUtils.IsValidMultiplier(value)
    return type(value) == "number" and value > 0 and value < math.huge
end

--- Returns the enemy scaling multiplier for key, or 1 when scaling is off or the value is invalid.
---@param config CoopModConfig?
---@param key string
---@return number
function ScalingUtils.GetMultiplier(config, key)
    local scaling = config ~= nil and config.EnemyScaling
    if type(scaling) ~= "table" or scaling.Enabled ~= true then
        return 1
    end
    local value = scaling[key]
    if not ScalingUtils.IsValidMultiplier(value) then
        return 1
    end
    return value
end

return ScalingUtils