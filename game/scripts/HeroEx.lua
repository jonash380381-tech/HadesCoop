--
-- Copyright (c) Uladzislau Nikalayevich <thenormalnij@gmail.com>. All rights reserved.
-- Licensed under the MIT license. See LICENSE file in the project root for details.
--

---@type HeroContext
local HeroContext = ModRequire "HeroContext.lua"

---@class HeroEx
local HeroEx = {}

---@param hero table
---@return string
---@return string
function HeroEx.GetGiftAndAssist(hero)
    local currentGift, currentAssist
    if type(hero) ~= "table" or type(hero.Traits) ~= "table" then
        return currentGift, currentAssist
    end
    for _, trait in pairs(hero.Traits) do
        if not trait.InheritFrom then
            goto continue
        end

        if trait.InheritFrom[1] == "AssistTrait" then
            currentAssist = trait.Name
        elseif trait.InheritFrom[1] == "GiftTrait" then
            currentGift = trait.Name
        end

        ::continue::
    end


    return currentGift, currentAssist
end

---@param hero table
---@return string?
function HeroEx.GetWeapon(hero)
    if type(hero) ~= "table" or type(hero.Weapons) ~= "table" then
        return nil
    end
    for _, name in pairs(WeaponSets.HeroMeleeWeapons) do
        if hero.Weapons[name] then
            return name
        end
    end
end

---@param hero table
---@return string?
---@return number?
function HeroEx.GetHeroWeaponFull(hero)
    local weaponName = HeroEx.GetWeapon(hero)

    if not weaponName then
        DebugPrint { Text = GetDisplayName { Text = "HeroEx_NoWeapon" } }
        return
    end

    -- See #46
    -- Player 2 doesn't have a trait if weapon aspects aren't unlocked
    -- Use the first weapon aspect by default
    local weaponIndex = 1

    if type(WeaponUpgradeData) ~= "table" or type(WeaponUpgradeData[weaponName]) ~= "table" then
        return weaponName, weaponIndex
    end
    for index in pairs(WeaponUpgradeData[weaponName]) do
        local weaponData = WeaponUpgradeData[weaponName][index]
        local trait = hero.TraitDictionary[weaponData.TraitName or weaponData.RequiredInvestmentTraitName]
        if trait then
            ---@diagnostic disable-next-line: cast-local-type
            weaponIndex = index
            break
        end
    end

    return weaponName, weaponIndex
end


---@class ICreateFreshHeroArgs
---@field keepsake string
---@field assist string
---@field weaponName string
---@field weaponVariant number

-- Returns the aspect index when it is valid and unlocked, else nil (use default).
local function GetValidWeaponVariant(weaponName, weaponVariant)
    if type(weaponName) ~= "string" or type(weaponVariant) ~= "number" then
        return nil
    end
    local index = math.floor(weaponVariant)
    if index < 1 then
        return nil
    end
    local upgrades = type(WeaponUpgradeData) == "table" and WeaponUpgradeData[weaponName]
    if type(upgrades) ~= "table" or type(upgrades[index]) ~= "table" then
        return nil
    end
    if type(IsWeaponUpgradeUnlocked) == "function" and not IsWeaponUpgradeUnlocked(weaponName, index) then
        return nil
    end
    if type(GameState) ~= "table" or type(GameState.LastWeaponUpgradeData) ~= "table" then
        return nil
    end
    return index
end

---@param args ICreateFreshHeroArgs
function HeroEx.CreateFreshHero(args)
    local hero = CreateNewHero(nil, { WeaponName = args.weaponName })
    hero.InvulnerableFlags = {}
    hero.FreezeInputKeys = {}
    hero.DisableCombatControlsKeys = {}
    hero.ActiveEffects = {}

    if args.weaponName then
        local secondaryWeapon = WeaponData[args.weaponName].SecondaryWeapon
        if secondaryWeapon then
            hero.Weapons[secondaryWeapon] = true
        end
    end

    HeroContext.RunWithHeroContext(hero, function()
        EquipKeepsake(hero, args.keepsake, { SkipNewTraitHighlight = true })
        EquipAssist(hero, args.assist, { SkipNewTraitHighlight = true })

        local variant = GetValidWeaponVariant(args.weaponName, args.weaponVariant)
        local previous
        if variant then
            previous = GameState.LastWeaponUpgradeData[args.weaponName]
            GameState.LastWeaponUpgradeData[args.weaponName] = { Index = variant }
        end
        local ok, err = pcall(EquipWeaponUpgrade, hero, { SkipTraitHighlight = true })
        if variant then
            GameState.LastWeaponUpgradeData[args.weaponName] = previous
        end
        if not ok then
            error(err)
        end
        InitHeroLastStands(hero)

        hero.MaxHealth = hero.MaxHealth +
        GetNumMetaUpgrades("HealthMetaUpgrade") * MetaUpgradeData.HealthMetaUpgrade.ChangeValue
        hero.Health = hero.MaxHealth
    end)

    return hero
end

---@param hero table
---@param position number?
function HeroEx.ShowHero(hero, position)
    SetColor { Id = hero.ObjectId, Color = { 255, 255, 255, 255 } }
    if position ~= nil then
        Teleport { Id = hero.ObjectId, DestinationId = position }
    end
end

---@param hero table
function HeroEx.HideHero(hero)
    local weaponsToHide = { "RangedWeapon" }
    for _, weaponName in ipairs(WeaponSets.HeroMeleeWeapons) do
        if hero.Weapons[weaponName] then
            table.insert(weaponsToHide, weaponName)
        end
    end

    UnequipWeapon { DestinationId = hero.ObjectId, Names = weaponsToHide, UnloadPackages = false }
    SetColor { Id = hero.ObjectId, Color = { 255, 255, 255, 0 } }
    Teleport { Id = hero.ObjectId, DestinationId = hero.ObjectId, OffsetX = -10000 }
end

return HeroEx