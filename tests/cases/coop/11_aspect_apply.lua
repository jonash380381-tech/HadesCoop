local H = dofile("tests/helpers.lua")

local HeroContext = {
    RunWithHeroContext = function(hero, fn) return fn() end,
}
ModRequire = function(path)
    if path == "HeroContext.lua" then return HeroContext end
    error("unexpected ModRequire: " .. tostring(path))
end

DebugPrint = function() end
GetDisplayName = function(args) return tostring(args.Text) end
CreateNewHero = function() return { ObjectId = 1, Weapons = {}, TraitDictionary = {}, Health = 50, MaxHealth = 50 } end
WeaponData = { SwordWeapon = { SecondaryWeapon = nil } }
WeaponSets = { HeroMeleeWeapons = { "SwordWeapon" } }
WeaponUpgradeData = {
    SwordWeapon = {
        [1] = { TraitName = "SwordBaseUpgradeTrait" },
        [2] = { TraitName = "SwordAspect2Trait" },
        [3] = { TraitName = "SwordAspect3Trait" },
    },
}
IsWeaponUpgradeUnlocked = function(weaponName, index) return index ~= 3 end
local previous = { Index = 1 }
GameState = { LastWeaponUpgradeData = { SwordWeapon = previous } }
EquipKeepsake = function() end
EquipAssist = function() end
InitHeroLastStands = function() end
GetNumMetaUpgrades = function() return 0 end
MetaUpgradeData = { HealthMetaUpgrade = { ChangeValue = 5 } }

local seenIndex
EquipWeaponUpgrade = function()
    seenIndex = GameState.LastWeaponUpgradeData.SwordWeapon and GameState.LastWeaponUpgradeData.SwordWeapon.Index
end

local HeroEx = H.load("game/scripts/HeroEx.lua")

-- valid unlocked aspect applies while EquipWeaponUpgrade runs, then global is restored
seenIndex = nil
local hero = HeroEx.CreateFreshHero({ weaponName = "SwordWeapon", weaponVariant = 2 })
assert(hero ~= nil, "hero created")
assert(seenIndex == 2, "aspect 2 applied, got " .. tostring(seenIndex))
assert(GameState.LastWeaponUpgradeData.SwordWeapon == previous, "global aspect restored")

-- locked aspect falls back to default
seenIndex = nil
HeroEx.CreateFreshHero({ weaponName = "SwordWeapon", weaponVariant = 3 })
assert(seenIndex == 1, "locked aspect falls back to 1, got " .. tostring(seenIndex))

-- invalid aspect falls back to default
seenIndex = nil
HeroEx.CreateFreshHero({ weaponName = "SwordWeapon", weaponVariant = 99 })
assert(seenIndex == 1, "unknown aspect falls back to 1, got " .. tostring(seenIndex))

-- explicit aspect 1 is authoritative even when the global holds another aspect
GameState.LastWeaponUpgradeData.SwordWeapon = { Index = 2 }
seenIndex = nil
HeroEx.CreateFreshHero({ weaponName = "SwordWeapon", weaponVariant = 1 })
assert(seenIndex == 1, "explicit aspect 1 applied, got " .. tostring(seenIndex))
assert(GameState.LastWeaponUpgradeData.SwordWeapon.Index == 2, "global restored to 2")
GameState.LastWeaponUpgradeData.SwordWeapon = previous

-- error restores global and is re-raised
EquipWeaponUpgrade = function() error("boom") end
local ok = pcall(HeroEx.CreateFreshHero, { weaponName = "SwordWeapon", weaponVariant = 2 })
assert(ok == false, "error is raised")
assert(GameState.LastWeaponUpgradeData.SwordWeapon == previous, "global restored on error")

print("PASS aspect apply")