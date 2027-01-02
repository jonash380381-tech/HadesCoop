--
-- Copyright (c) Uladzislau Nikalayevich <thenormalnij@gmail.com>. All rights reserved.
-- Licensed under the MIT license. See LICENSE file in the project root for details.
--

---@type GameModifed
local GameModifed = ModRequire "GameModifed.lua"
---@type HeroContext
local HeroContext = ModRequire "HeroContext.lua"
---@type CoopControl
local CoopControl = ModRequire "CoopControl.lua"
---@type HeroEx
local HeroEx = ModRequire "HeroEx.lua"
---@type RunEx
local RunEx = ModRequire "RunEx.lua"
---@type PlayerVisibilityHelper
local PlayerVisibilityHelper = ModRequire "PlayerVisibilityHelper.lua"
---@type CoopModConfig
local Config = ModRequire "config.lua"
---@type KeepsakeSelection
local KeepsakeSelection = ModRequire "KeepsakeSelection.lua"
---@type AspectSelection
local AspectSelection = ModRequire "AspectSelection.lua"
---@type TwoPlayerLog
local TwoPlayerLog = ModRequire "TwoPlayerLog.lua"

---@class CoopPlayers
local CoopPlayers = {}

-- Version of the co-op save data this build can read.
CoopPlayers.COOP_SAVE_VERSION = 1

---@private
---@type table<number, table>
CoopPlayers.PlayerUnitIdToHero = {}
---@private
---@type table[]
CoopPlayers.CoopHeroes = {}

function CoopPlayers.IsPlayerHero(t)
    for i = 1, #CoopPlayers.CoopHeroes do
        if CoopPlayers.CoopHeroes[i] == t then
            return true
        end
    end
    return false
end

function CoopPlayers.GetMainHero()
    return CoopPlayers.CoopHeroes[1]
end

---@return number
function CoopPlayers.GetPlayersCount()
    return CoopGetPlayersCount()
end

---@param unitId integer
---@return boolean
function CoopPlayers.IsPlayerUnit(unitId)
    return CoopPlayers.PlayerUnitIdToHero[unitId] and true
end

function CoopPlayers.SetMainHero(hero)
    DebugPrint{Text = GetDisplayName { Text = "CoopPlayers_SetMainHero" } .. tostring(hero) }
    CoopPlayers.CoopHeroes[1] = hero
    if hero.ObjectId then
        CoopPlayers.PlayerUnitIdToHero[hero.ObjectId] = hero
    end
end

function CoopPlayers.GetHero(playerId)
    return CoopPlayers.CoopHeroes[playerId]
end

function CoopPlayers.PlayersIterator()
    return ipairs(CoopPlayers.CoopHeroes)
end

function CoopPlayers.AdditionalHeroesIterator()
    local interator, t, prevKey = ipairs(CoopPlayers.CoopHeroes)
    prevKey = 1
    return interator, t, prevKey
end

---@param hero table
function CoopPlayers.GetPlayerByHero(hero)
    for playerId = 1, #CoopPlayers.CoopHeroes do
        if CoopPlayers.CoopHeroes[playerId] == hero then
            return playerId
        end
    end
end

function CoopPlayers.GetHeroByUnit(unitId)
    return CoopPlayers.PlayerUnitIdToHero[unitId]
end

---@return table<number>
function CoopPlayers.GetUnits()
    local out = {}
    for unit in pairs(CoopPlayers.PlayerUnitIdToHero) do
        table.insert(out, unit)
    end
    return out
end

function CoopPlayers.InitCoopPlayer()
    local playerId = 2

    if not CoopHasPlayer(playerId) then
        playerId = CoopCreatePlayer()
        CoopControl.InitControlSchemas()
    end

    return playerId
end

---@return boolean
function CoopPlayers.HasAlivePlayers()
    for _, hero in CoopPlayers.PlayersIterator() do
        if hero and not hero.IsDead then
            return true
        end
    end

    return false
end

function CoopPlayers.OnAllPlayersDead()
    -- The main player can changed when Player 1 is dead
    -- We should reset the player after death
    HeroContext.SetDefaultHero(CoopPlayers.GetMainHero())

    -- Heal all players in the Hades home
    for _, hero in CoopPlayers.PlayersIterator() do
        hero.Health = hero.MaxHealth or 50
    end

    -- Sometimes we change control schemas during the run
    -- We need reset it whe the run is finished
    CoopControl.ResetAllPlayers("UserDefined")
end

---@return table[]
function CoopPlayers.GetAliveHeroes()
    local out = {}
    for _, hero in CoopPlayers.PlayersIterator() do
        if hero and not hero.IsDead then
            table.insert(out, hero)
        end
    end

    return out
end

---@return table?
function CoopPlayers.GetFirstAliveHero()
    for _, hero in CoopPlayers.PlayersIterator() do
        if hero and not hero.IsDead then
            return hero
        end
    end
end

function CoopPlayers.RestoreSavedHero(playerId)
    local hero = CurrentRun and CurrentRun["Hero" .. playerId]
    DebugPrint { Text = GetDisplayName { Text = "CoopPlayers_RestoreHero" } .. tostring(playerId) .. " " .. tostring(hero) }
    if type(hero) ~= "table" then
        if type(DebugPrint) == "function" then
            DebugPrint { Text = "COOP: invalid saved hero for player " .. tostring(playerId) }
        end
        return
    end
    if CurrentRun and type(CurrentRun.CoopSaveVersion) == "number" and CurrentRun.CoopSaveVersion > CoopPlayers.COOP_SAVE_VERSION then
        if type(DebugPrint) == "function" then
            DebugPrint { Text = "COOP: save from newer version, skipping player " .. tostring(playerId) }
        end
        return
    end
    CoopPlayers.CoopHeroes[playerId] = hero
    if not hero.IsDead and type(hero.ObjectId) == "number" then
        CoopPlayers.InitCoopUnit(playerId)
    end
end

local function GetFreshHeroChoices(playerId)
    local keepsake = GameState.LastAwardTrait
    local weaponName = WeaponSets.HeroMeleeWeapons[1]
    local weaponVariant = 1
    if playerId ~= 2 then
        return keepsake, weaponName, weaponVariant
    end
    local ks = KeepsakeSelection.GetKeepsake(Config.KeepsakeSelection, playerId)
    if ks ~= nil then
        keepsake = ks
        TwoPlayerLog.Log("keepsake_picked", playerId, "fresh_hero", ks)
    end
    local ws = AspectSelection.GetWeapon(Config.AspectSelection, playerId, WeaponSets.HeroMeleeWeapons)
    if ws ~= nil then
        weaponName = ws
        weaponVariant = AspectSelection.GetAspect(Config.AspectSelection, playerId)
        TwoPlayerLog.Log("aspect_picked", playerId, "fresh_hero", ws)
    end
    return keepsake, weaponName, weaponVariant
end

function CoopPlayers.InitCoopUnit(playerId)
    local unit = CoopCreatePlayerUnit(playerId)

    if not unit then
        return false
    end

    local hero = CoopPlayers.CoopHeroes[playerId]
    if not hero then
        local keepsake, weaponName, weaponVariant = GetFreshHeroChoices(playerId)
        hero = HeroEx.CreateFreshHero{
            keepsake = keepsake;
            assist = GameState.LastAssistTrait;
            weaponName = weaponName;
            weaponVariant = weaponVariant;
        }
    end

    DebugPrint { Text = GetDisplayName { Text = "CoopPlayers_CreateHero" } .. tostring(playerId) }

    CoopPlayers.PlayerUnitIdToHero[unit] = hero
    CoopPlayers.CoopHeroes[playerId] = hero
    CurrentRun["Hero" .. playerId] = hero

    PlayerVisibilityHelper.AddPlayerMarkers(playerId, unit)

    HeroContext.RunWithHeroContext(hero, GameModifed.SetupAdditional, CurrentRun, nil, hero, unit)

    SetUntargetable { Id = hero.ObjectId }
    -- Disables bow arrow bounces
    SetUnitProperty { DestinationId = unit, Property = "FriendlyToPlayer", Value = true }

    return hero
end

---@param playerId number
function CoopPlayers.RecreateFreshHeroWithCurrentMeta(playerId)
    local hero = CoopPlayers.CoopHeroes[playerId]
    local currentUnit = hero.ObjectId
    local keepsake, assist = HeroEx.GetGiftAndAssist(hero)
    local weaponName, weaponIndex = HeroEx.GetHeroWeaponFull(hero)

    weaponName = weaponName or WeaponSets.HeroMeleeWeapons[1]
    weaponIndex = weaponIndex or 1

    hero = HeroEx.CreateFreshHero{
        keepsake = keepsake;
        assist = assist;
        weaponName = weaponName;
        weaponVariant = weaponIndex;
    }

    if currentUnit then
        CoopPlayers.PlayerUnitIdToHero[currentUnit] = hero
    end
    CoopPlayers.CoopHeroes[playerId] = hero
    CurrentRun["Hero" .. playerId] = hero
end

function CoopPlayers.RecreateAllAdditionalPlayers()
    for playerIndex = 2, CoopPlayers.GetPlayersCount() do
        CoopPlayers.RecreateFreshHeroWithCurrentMeta(playerIndex)
    end
end

function CoopPlayers.UpdateMainHero()
    local hero = CoopPlayers.GetMainHero()
    CoopPlayers.PlayerUnitIdToHero[hero.ObjectId] = hero
    SetUntargetable { Id = hero.ObjectId }
end

function CoopPlayers.CoopInit()
    CoopPlayers.InitCoopPlayer()

    if RunEx.WasTheFirstRunStarted() then
        return
    end

    CoopPlayers.CoopHeroes[1] = CurrentRun.Hero

    if RunEx.IsRunEnded() then
        -- Create fresh hero for all players
        for playerId = 2, CoopPlayers.GetPlayersCount() do
            local keepsake, weaponName, weaponVariant = GetFreshHeroChoices(playerId)
            CoopPlayers.CoopHeroes[playerId] = HeroEx.CreateFreshHero {
                keepsake = keepsake,
                assist = GameState.LastAssistTrait,
                weaponName = weaponName,
                weaponVariant = weaponVariant,
            }
        end
    else
        -- Load saved heroes, but only when the save version is supported.
        if type(CurrentRun.CoopSaveVersion) == "number" and CurrentRun.CoopSaveVersion > CoopPlayers.COOP_SAVE_VERSION then
            if type(DebugPrint) == "function" then
                DebugPrint { Text = "COOP: save from newer version, skipping coop load" }
            end
        else
            for playerId = 2, CoopPlayers.GetPlayersCount() do
                local savedHero = CurrentRun["Hero" .. playerId]
                if type(savedHero) == "table" then
                    CoopPlayers.CoopHeroes[playerId] = savedHero
                end
            end
        end
    end
end

---@param playerId number
function CoopPlayers.RemovePlayer(playerId)
    local hero = CoopPlayers.CoopHeroes[playerId]
    if type(hero) == "table" and type(hero.ObjectId) == "number" then
        CoopPlayers.PlayerUnitIdToHero[hero.ObjectId] = nil
    end
    CoopPlayers.CoopHeroes[playerId] = nil
    if CurrentRun then
        CurrentRun["Hero" .. playerId] = nil
    end
    if type(PlayerVisibilityHelper) == "table" and type(PlayerVisibilityHelper.Markers) == "table" then
        local marker = PlayerVisibilityHelper.Markers[playerId]
        if marker and marker.HasText and type(PlayerVisibilityHelper.DestroyTextLabel) == "function" then
            PlayerVisibilityHelper.DestroyTextLabel(marker.Unit)
        end
        PlayerVisibilityHelper.Markers[playerId] = nil
    end
end

return CoopPlayers
