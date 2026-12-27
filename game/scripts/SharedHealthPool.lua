-- Pure helper for shared health pool.

---@class SharedHealthPool
local SharedHealthPool = {}

function SharedHealthPool.ClampConfig(config)
    if type(config) ~= "table" then
        config = {}
    end
    if type(config.Enabled) ~= "boolean" then
        config.Enabled = false
    end
    return config
end

function SharedHealthPool.Combine(hp1, hp2)
    hp1 = tonumber(hp1) or 0
    hp2 = tonumber(hp2) or 0
    if hp1 < 0 then hp1 = 0 end
    if hp2 < 0 then hp2 = 0 end
    return hp1 + hp2
end

function SharedHealthPool.ApplyDamage(total, damage)
    total = tonumber(total) or 0
    damage = tonumber(damage) or 0
    if damage < 0 then damage = 0 end
    local next = total - damage
    if next < 0 then next = 0 end
    return next
end

function SharedHealthPool.Split(total, max1, max2)
    total = tonumber(total) or 0
    max1 = tonumber(max1) or 0
    max2 = tonumber(max2) or 0
    if total < 0 then total = 0 end
    if max1 < 0 then max1 = 0 end
    if max2 < 0 then max2 = 0 end
    local sum = max1 + max2
    if sum <= 0 then
        return { hp1 = 0, hp2 = 0 }
    end
    local hp1 = math.floor(total * max1 / sum + 0.5)
    local hp2 = total - hp1
    if hp2 < 0 then hp2 = 0 end
    return { hp1 = hp1, hp2 = hp2 }
end

function SharedHealthPool.AddPlayer(total, newHp)
    total = tonumber(total) or 0
    newHp = tonumber(newHp) or 0
    if newHp < 0 then newHp = 0 end
    return total + newHp
end

return SharedHealthPool