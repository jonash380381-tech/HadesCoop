-- Saves and loads menu-editable settings in a small user file.

---@class ConfigStore
local ConfigStore = {}

local FILE_NAME = "CoopUserConfig.txt"

local KEYS = {
    { path = "SafeMode", type = "boolean" },
    { path = "TextAbovePlayersEnabled", type = "boolean" },
    { path = "Player1HasOutline", type = "boolean" },
    { path = "Player2HasOutline", type = "boolean" },
    { path = "EnemyScaling.Enabled", type = "boolean" },
    { path = "EnemyScaling.EnemyHealthMultiplier", type = "number" },
    { path = "EnemyScaling.EnemyDamageMultiplier", type = "number" },
    { path = "EnemyScalingPresets.Enabled", type = "boolean" },
    { path = "EnemyScalingPresets.Preset", type = "string" },
    { path = "ReviveTimer.Enabled", type = "boolean" },
    { path = "ReviveTimer.Seconds", type = "number" },
    { path = "SharedHealthPool.Enabled", type = "boolean" },
    { path = "KeepsakeSelection.Enabled", type = "boolean" },
    { path = "KeepsakeSelection.Player2Keepsake", type = "string" },
    { path = "AspectSelection.Enabled", type = "boolean" },
    { path = "AspectSelection.Player2Weapon", type = "string" },
    { path = "AspectSelection.Player2Aspect", type = "number" },
    { path = "ReviveOnClear.Enabled", type = "boolean" },
    { path = "ReviveOnClear.HealthShare", type = "number" },
}

local KEY_TYPES = nil
local function GetKeyTypes()
    if KEY_TYPES then
        return KEY_TYPES
    end
    KEY_TYPES = {}
    for _, entry in ipairs(KEYS) do
        KEY_TYPES[entry.path] = entry.type
    end
    return KEY_TYPES
end

local function GetValue(config, path)
    local current = config
    for part in string.gmatch(path, "[^%.]+") do
        if type(current) ~= "table" then
            return nil
        end
        current = current[part]
    end
    return current
end

local function SetValue(config, path, value)
    local parts = {}
    for part in string.gmatch(path, "[^%.]+") do
        parts[#parts + 1] = part
    end
    local current = config
    for i = 1, #parts - 1 do
        local key = parts[i]
        if type(current[key]) ~= "table" then
            current[key] = {}
        end
        current = current[key]
    end
    current[parts[#parts]] = value
end

local function Decode(keyType, raw)
    if keyType == "boolean" then
        if raw == "true" then
            return true
        elseif raw == "false" then
            return false
        end
        return nil
    elseif keyType == "number" then
        local n = tonumber(raw)
        if n == nil or n ~= n or n == math.huge or n == -math.huge then
            return nil
        end
        return n
    end
    return raw
end

function ConfigStore.DefaultPath()
    local info = debug and debug.getinfo and debug.getinfo(1, "S")
    local source = info and info.source or ""
    local dir = source:match("^@(.*)[/\\][^/\\]*$")
    if dir and #dir > 0 then
        return dir .. "/" .. FILE_NAME
    end
    return FILE_NAME
end

function ConfigStore.Save(config, path)
    if type(config) ~= "table" or type(path) ~= "string" or #path == 0 then
        return false
    end
    local f, err = io.open(path, "w")
    if not f then
        return false, err
    end
    for _, entry in ipairs(KEYS) do
        local value = GetValue(config, entry.path)
        if type(value) == entry.type then
            local text = tostring(value):gsub("[\r\n]", " ")
            local ok, err = f:write(entry.path .. "=" .. text .. "\n")
            if not ok then
                f:close()
                return false, err
            end
        end
    end
    local ok, err = f:close()
    if not ok then
        return false, err
    end
    return true
end

function ConfigStore.Load(path)
    if type(path) ~= "string" or #path == 0 then
        return nil
    end
    local f = io.open(path, "r")
    if not f then
        return nil
    end
    local values = {}
    for line in f:lines() do
        local key, raw = line:match("^([%w_%.]+)=(.*)$")
        local keyType = key and GetKeyTypes()[key]
        if keyType then
            local value = Decode(keyType, raw)
            if value ~= nil then
                values[key] = value
            end
        end
    end
    f:close()
    return values
end

function ConfigStore.Apply(config, values)
    if type(config) ~= "table" or type(values) ~= "table" then
        return 0
    end
    local count = 0
    for _, entry in ipairs(KEYS) do
        local value = values[entry.path]
        if type(value) == entry.type then
            SetValue(config, entry.path, value)
            count = count + 1
        end
    end
    return count
end

return ConfigStore