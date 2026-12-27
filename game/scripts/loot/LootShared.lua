--
-- Copyright (c) Uladzislau Nikalayevich <thenormalnij@gmail.com>. All rights reserved.
-- Licensed under the MIT license. See LICENSE file in the project root for details.
--

---@type HeroContext
local HeroContext = ModRequire "../HeroContext.lua"
---@type CoopPlayers
local CoopPlayers = ModRequire "../CoopPlayers.lua"
---@type HeroContextProxyStore
local HeroContextProxyStore = ModRequire "../HeroContextProxyStore.lua"
---@type LootQuery
local LootQuery = ModRequire "LootQuery.lua"

---@class LootShared : ILootDelivery
local LootShared = {}

function LootShared.InitHooks()
end

---@param baseFun fun(run: table, room: table)
---@param run table
---@param room table
function LootShared.OnUnlockedRewardedRoom(baseFun, run, room)
    local playerIndex = LootQuery.UseNextHeroForLoot()
    if playerIndex then
        room.CoopModPlayerId = playerIndex
        HeroContext.RunWithHeroContext(CoopPlayers.GetHero(playerIndex), baseFun, run, room)
    else
        baseFun(run, room)
    end
end

---@param baseFun fun(eventSource: table, args: table)
---@param eventSource table
---@param args table
function LootShared.SpawnRoomReward(baseFun, eventSource, args)
    local room = CurrentRun and CurrentRun.CurrentRoom
    if type(room) ~= "table" then
        if type(DebugPrint) == "function" then
            DebugPrint { Text = "COOP: missing room reward, skipping" }
        end
        return baseFun(eventSource, args)
    end
    local roomRewardPredefinedPlayerId = room.CoopModPlayerId

    local hero = roomRewardPredefinedPlayerId and CoopPlayers.GetHero(roomRewardPredefinedPlayerId) or CurrentRun.Hero

    if hero and hero.IsDead then
        local alternativePlayerIndex
        if roomRewardPredefinedPlayerId then
            alternativePlayerIndex = LootQuery.UseNextHeroForLoot()

            if not alternativePlayerIndex then
                DebugPrint { Text = GetDisplayName { Text = "LootShared_NoAlternative" } }
                return baseFun(eventSource, args)
            end

            hero = CoopPlayers.GetHero(alternativePlayerIndex)
        else
            hero = nil
        end
    end

    if not hero then
        hero = CoopPlayers.GetAliveHeroes()[1]

        if not hero then
            DebugPrint { Text = GetDisplayName { Text = "LootShared_AllDead" } }
            return baseFun(eventSource, args)
        end
    end

    HeroContext.RunWithHeroContextAwait(hero, baseFun, eventSource, args)
end

---@param heroesCount number
function LootShared.Reset(heroesCount)
    HeroContextProxyStore.GetOrCreate("LootTypeHistory"):Reset()
    LootQuery.Reset(heroesCount)
end

---@param baseFun fun(args: table): table
---@param hero table
---@param args table
---@return table
function LootShared.GiveBlindLoot(baseFun, hero, args)
    return HeroContext.RunWithHeroContextReturn(hero, baseFun, args)
end

---@param baseFun fun(args: table): table
---@param args table
---@return table
function LootShared.GiveLoot(baseFun, args)
    return baseFun(args)
end

---@param loot table
---@param hero table
function LootShared.CanUseHeroLoot(loot, hero)
    return true
end

return LootShared
