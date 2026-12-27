-- Debug logging for two-player choices. Off by default.

---@class TwoPlayerLog
local TwoPlayerLog = {}

---@type CoopModConfig
local Config = nil
pcall(function() Config = ModRequire "config.lua" end)

local function isEnabled()
    if type(Config) ~= "table" then return false end
    if type(Config.Debug) ~= "table" then return false end
    return Config.Debug.TwoPlayerLog == true
end

function TwoPlayerLog.Log(event, playerId, chamber, detail)
    if not isEnabled() then return end
    local p = "p" .. tostring(playerId or 0)
    chamber = tostring(chamber or "")
    detail = tostring(detail or "")
    local line = "COOP2P|" .. tostring(event) .. "|" .. p .. "|" .. chamber .. "|" .. detail
    if type(DebugPrint) == "function" then
        DebugPrint { Text = line }
    elseif type(print) == "function" then
        print(line)
    end
end

return TwoPlayerLog