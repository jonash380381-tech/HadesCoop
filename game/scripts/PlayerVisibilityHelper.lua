--
-- Copyright (c) Uladzislau Nikalayevich <thenormalnij@gmail.com>. All rights reserved.
-- Licensed under the MIT license. See LICENSE file in the project root for details.
--

---@type CoopModConfig
local Config = ModRequire "config.lua"

---@class PlayerVisibilityHelper
local PlayerVisibilityHelper = {}

---@type table<number, { Unit: number, HasText: boolean }>
PlayerVisibilityHelper.Markers = {}

---@param playerId number
---@param unit number
---@return boolean
function PlayerVisibilityHelper.CreateTextLabel(playerId, unit)
    if type(CreateTextBox) ~= "function" then
        return false
    end

    local ok = pcall(CreateTextBox, MergeTables(Config.TextAbovePlayersParams or {}, {
        Id = unit,
        Text = "P" .. tostring(playerId),
    }))
    return ok == true
end

---@param unit number
function PlayerVisibilityHelper.DestroyTextLabel(unit)
    if type(DestroyTextBox) == "function" then
        pcall(DestroyTextBox, { Id = unit })
    end
end

---@param enabled boolean
function PlayerVisibilityHelper.SetTextAbovePlayersEnabled(enabled)
    local value = enabled == true
    Config.TextAbovePlayersEnabled = value

    for playerId, marker in pairs(PlayerVisibilityHelper.Markers) do
        if value and not marker.HasText then
            marker.HasText = PlayerVisibilityHelper.CreateTextLabel(playerId, marker.Unit)
        elseif not value and marker.HasText then
            PlayerVisibilityHelper.DestroyTextLabel(marker.Unit)
            marker.HasText = false
        end
    end
end

function PlayerVisibilityHelper.ToggleTextAbovePlayers()
    PlayerVisibilityHelper.SetTextAbovePlayersEnabled(not Config.TextAbovePlayersEnabled)
end

---@param playerId number
---@param unit number
function PlayerVisibilityHelper.AddPlayerMarkers(playerId, unit)
    if type(unit) ~= "number" then
        return
    end

    local previous = PlayerVisibilityHelper.Markers[playerId]
    if previous and previous.Unit ~= unit and previous.HasText then
        PlayerVisibilityHelper.DestroyTextLabel(previous.Unit)
    end

    local marker = {
        Unit = unit,
        HasText = false,
    }

    if Config["Player" .. playerId .. "HasOutline"] then
        AddOutline(
            MergeTables(Config["Player" .. playerId .. "Outline"], { Id = unit })
        )
    end
    if Config.TextAbovePlayersEnabled then
        marker.HasText = PlayerVisibilityHelper.CreateTextLabel(playerId, unit)
    end

    PlayerVisibilityHelper.Markers[playerId] = marker
end

return PlayerVisibilityHelper
