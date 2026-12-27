-- Projectile damage scaling: only attackers that are the active enemy instance scale.
local H = dofile("tests/helpers.lua")

local config = H.load("game/scripts/config.lua")
config.EnemyScaling = { Enabled = true, EnemyHealthMultiplier = 1.0, EnemyDamageMultiplier = 1.5 }

local hero = { ObjectId = 40001 }
local damageCoop = {
    IsPlayerHero = function(t) return t == hero end,
    GetHero = function() return hero end,
    GetMainHero = function() return hero end,
    GetHeroByUnit = function() return nil end,
}
local modules = {
    ["../CoopPlayers.lua"] = damageCoop,
    ["../HeroContext.lua"] = { RunWithHeroContext = function(h, fn, ...) return fn(...) end },
    ["../SecondPlayerUI.lua"] = { UpdateHealthUI = function() end },
    ["../HeroContextWrapper.lua"] = { WrapTriggerHero = function() end },
    ["../HookUtils.lua"] = { wrap = function() end },
    ["../config.lua"] = config,
    ["../ScalingUtils.lua"] = H.load("game/scripts/ScalingUtils.lua"),
}
ModRequire = function(path)
    local m = modules[path]
    if not m then error("unexpected ModRequire: " .. tostring(path)) end
    return m
end

local capturedHandler = nil
OnHit = function(args) capturedHandler = args[1] end
OnProjectileDeath = function() end
UpdateHealthUI = function() end
ActiveEnemies = {}

H.load("game/scripts/hooks/DamageHooks.lua")
OnHit({ function(t) end })
assert(type(capturedHandler) == "function", "handler must be captured")

local enemy = { ObjectId = 50001, Name = "Melee" }
ActiveEnemies = { [50001] = enemy }

-- Valid enemy attacker (projectile from an active enemy): damage scales.
local t = { AttackerTable = enemy, TriggeredByTable = hero, DamageAmount = 20 }
capturedHandler(t)
assert(t.DamageAmount == 30, "valid enemy projectile must scale damage, got " .. tostring(t.DamageAmount))

-- Attacker not in ActiveEnemies (different instance, same ObjectId): no scaling.
local fake = { ObjectId = 50001, Name = "Fake" }
reset = function() end
local t2 = { AttackerTable = fake, TriggeredByTable = hero, DamageAmount = 20 }
capturedHandler(t2)
assert(t2.DamageAmount == 20, "non-active attacker must not scale, got " .. tostring(t2.DamageAmount))

-- Nil attacker: no scaling.
local t3 = { AttackerTable = nil, TriggeredByTable = hero, DamageAmount = 20 }
capturedHandler(t3)
assert(t3.DamageAmount == 20, "nil attacker must not scale")

print("PASS projectile damage scaling")