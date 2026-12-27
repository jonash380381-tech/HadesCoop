--
-- Copyright (c) Uladzislau Nikalayevich <thenormalnij@gmail.com>. All rights reserved.
-- Licensed under the MIT license. See LICENSE file in the project root for details.
--

---@type CoopPlayers
local CoopPlayers = ModRequire "CoopPlayers.lua"

---@class CombinedTraitsUI
local CombinedTraitsUI = {}

---@private
CombinedTraitsUI.isTraitsContextSwithInFrogress = false

---@private
CombinedTraitsUI.currentTraitsHero = nil

---@public
function CombinedTraitsUI.ChangeHeroInTraitsMenu()
    if CombinedTraitsUI.isTraitsContextSwithInFrogress then
        return
    end

    local currentHeroInMenu = CombinedTraitsUI.GetCurrentTraitHero()
    if CurrentRun.Hero == currentHeroInMenu then
        return
    end

    CombinedTraitsUI.isTraitsContextSwithInFrogress = true

    CombinedTraitsUI.RemoveHeroTrait(currentHeroInMenu)

    CombinedTraitsUI.currentTraitsHero = CurrentRun.Hero
    CombinedTraitsUI.AddHeroTraits(CombinedTraitsUI.currentTraitsHero)

    if CurrentRun and CurrentRun.CurrentRoom then
        TraitUIActivateTraits()
    end

    CombinedTraitsUI.isTraitsContextSwithInFrogress = false
end

---@private
---@param hero table
function CombinedTraitsUI.RemoveHeroTrait(hero)
    for _, trait in pairs(hero.Traits) do
        TraitUIRemove(trait)
    end
    UpdateNumHiddenTraits()
end

---@private
---@param hero table
function CombinedTraitsUI.AddHeroTraits(hero)
    local showingTraits = {}

    for _, traitData in pairs(hero.Traits) do
        local traitDatas = showingTraits[traitData.Name]
        if not traitDatas then
            traitDatas = {}
            showingTraits[traitData.Name] = traitDatas
            table.insert(traitDatas, traitData)
        else
            local isNewTrait = true
            for i, shownTrait in pairs(traitDatas) do
                if AreTraitsIdentical(traitData, shownTrait) then
                    isNewTrait = false
                    if shownTrait.Rarity ~= nil and traitData.Rarity ~= nil and GetRarityValue(shownTrait.Rarity) < GetRarityValue(traitData.Rarity) then
                        traitDatas[i] = traitData
                    end
                    break
                end
            end
            if isNewTrait then
                table.insert(traitDatas, traitData)
            end
        end
    end

    for _, traitDatas in pairs(showingTraits) do
        for i, traitData in pairs(traitDatas) do
            TraitUIAdd(traitData, true)
        end
    end

    if CurrentRun.EnemyUpgrades then
        for k, upgradeName in pairs(CurrentRun.EnemyUpgrades) do
            local upgradeData = EnemyUpgradeData[upgradeName]
            TraitUIAdd(upgradeData, true)
        end
    end

    local numHidden = GetNumHiddenTraits()
    if numHidden > 0 then
        UpdateAdditionalTraitHint(numHidden)
        FadeObstacleIn {
            Id = ScreenAnchors.AdditionalTraitHint,
            IncludeText = true,
            Duration = CombatUI.FadeInDuration,
            Distance =
                CombatUI.FadeDistance.Trait,
            Direction = 0
        }
    else
        HideObstacle {
            Id = ScreenAnchors.AdditionalTraitHint,
            IncludeText = true,
            Distance = CombatUI.FadeDistance.Trait,
            Angle = 180,
            Duration = CombatUI.TraitFadeDuration,
            SmoothStep = true
        }
    end
end

function CombinedTraitsUI.GetCurrentTraitHero()
    return CombinedTraitsUI.currentTraitsHero or CoopPlayers.GetMainHero()
end

return CombinedTraitsUI
