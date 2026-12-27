-- Enemy scaling tests: config defaults, enemy health scaling and enemy damage scaling.
local H = dofile("tests/helpers.lua")

local ScalingUtils = H.load("game/scripts/ScalingUtils.lua")
local config = H.load("game/scripts/config.lua")
assert(type(config.EnemyScaling) == "table", "EnemyScaling config table is missing")
assert(config.EnemyScaling.Enabled == false, "EnemyScaling must be off by default")
assert(config.EnemyScaling.EnemyHealthMultiplier == 1.0, "health multiplier default")
assert(config.EnemyScaling.EnemyDamageMultiplier == 1.0, "damage multiplier default")
assert(config.LootDelivery == "RoomDuplicated", "existing config keys must stay")
assert(config.Debug.LogHookErrors == false, "existing debug key must stay")

local function setScaling(enabled, health, damage)
    config.EnemyScaling.Enabled = enabled
    config.EnemyScaling.EnemyHealthMultiplier = health
    config.EnemyScaling.EnemyDamageMultiplier = damage
end

-- ---------- Enemy health scaling (EnemyAiHooks.SetupEnemyObjectHook) ----------
local wrapped = {}
local baseCalls = {}
local coopStub = {
    GetAliveHeroes = function() return {} end,
    GetPlayersCount = function() return 2 end,
    GetHero = function() return nil end,
    PlayersIterator = function() return function() return nil end end,
}
local defaultHero = { ObjectId = 40000 }
local hookStub = {
    wrap = function(name, handler) wrapped[name] = handler end,
    onPreFunction = function() end,
    onPostFunction = function() end,
    replace = function() end,
}
local enemyModules = {
    ["../CoopPlayers.lua"] = coopStub,
    ["../HookUtils.lua"] = hookStub,
    ["../HeroContext.lua"] = {
        GetDefaultHero = function() return defaultHero end,
        RunWithHeroContextReturn = function(hero, fn, ...) return fn(...) end,
    },
    ["../HeroContextProxyStore.lua"] = { Get = function() return nil end },
    ["../TableUtils.lua"] = { copyTo = function() end },
    ["../config.lua"] = config,
    ["../ScalingUtils.lua"] = ScalingUtils,
}
ModRequire = function(path)
    local m = enemyModules[path]
    if not m then error("unexpected ModRequire: " .. tostring(path)) end
    return m
end

SetupEnemyObject = function(enemy, run, args)
    baseCalls[#baseCalls + 1] = { enemy = enemy, run = run, args = args }
    enemy.Health = enemy.MaxHealth
    return "setup-result"
end

local EnemyAiHooks = H.load("game/scripts/hooks/EnemyAiHooks.lua")
EnemyAiHooks.InitHooks()
assert(type(wrapped.SetupEnemyObject) == "function", "SetupEnemyObject hook must be registered")

local function runSetup(enemy, run, args)
    return wrapped.SetupEnemyObject(SetupEnemyObject, enemy, run, args)
end

-- Disabled: multipliers are ignored and behavior is unchanged
setScaling(false, 2.0, 2.0)
local enemy = { Name = "Melee", MaxHealth = 100, Health = 0 }
local runTable, setupArgs = {}, { SkipPresentation = true }
local ret = runSetup(enemy, runTable, setupArgs)
assert(ret == "setup-result", "post hook must keep the base return value")
assert(#baseCalls == 1 and baseCalls[1].enemy == enemy, "base must get the enemy")
assert(baseCalls[1].run == runTable and baseCalls[1].args == setupArgs, "base must get run and args")
assert(enemy.MaxHealth == 100 and enemy.Health == 100, "disabled: health must not change")
assert(enemy.CoopHealthScaled == nil, "disabled: enemy must not be marked")

-- Enabled with 1.0 multiplier: no change, no mark
setScaling(true, 1.0, 1.0)
enemy = { Name = "Melee", MaxHealth = 100, Health = 0 }
runSetup(enemy, runTable, setupArgs)
assert(enemy.MaxHealth == 100 and enemy.Health == 100, "1.0 multiplier: health must not change")
assert(enemy.CoopHealthScaled == nil, "1.0 multiplier: enemy must not be marked")

-- Enabled with 1.5 health multiplier: max and current health scale
setScaling(true, 1.5, 1.0)
enemy = { Name = "Melee", MaxHealth = 100, Health = 0 }
runSetup(enemy, runTable, setupArgs)
assert(enemy.MaxHealth == 150, "health multiplier: MaxHealth expected 150, got " .. tostring(enemy.MaxHealth))
assert(enemy.Health == 150, "health multiplier: Health expected 150, got " .. tostring(enemy.Health))
assert(enemy.CoopHealthScaled == true, "health multiplier: enemy must be marked")

-- Apply once per enemy: a second SetupEnemyObject call must not scale again
local callsBefore = #baseCalls
runSetup(enemy, runTable, setupArgs)
assert(#baseCalls == callsBefore + 1, "base must still run on the second call")
assert(enemy.MaxHealth == 150 and enemy.Health == 150, "health must be scaled only once")

-- Pre-damaged enemy keeps its current health fraction
enemy = { Name = "Melee", MaxHealth = 200 }
wrapped.SetupEnemyObject(function(e) e.Health = 160; return 7 end, enemy, runTable, setupArgs)
assert(enemy.MaxHealth == 300 and enemy.Health == 240, "pre-damaged enemy must scale by the same factor")

-- Missing or bad enemy health values are ignored safely
for _, badMax in ipairs({ false, 0, -10, "100" }) do
    enemy = { Name = "Melee", MaxHealth = badMax, Health = 5 }
    runSetup(enemy, runTable, setupArgs)
    assert(enemy.MaxHealth == badMax, "bad MaxHealth must stay unchanged")
    assert(enemy.CoopHealthScaled == nil, "bad MaxHealth must not be marked")
end

-- Allied summons are not scaled
HeroData = { DefaultHero = { HeroAlliedUnits = { DusaSummon = true } } }
enemy = { Name = "DusaSummon", MaxHealth = 100, Health = 0 }
runSetup(enemy, runTable, setupArgs)
assert(enemy.MaxHealth == 100 and enemy.Health == 100, "allied summon must not be scaled")
assert(enemy.CoopHealthScaled == nil, "allied summon must not be marked")
HeroData = nil

-- Invalid multiplier values fall back to 1 (no scaling)
for _, bad in ipairs({ "1.5", 0, -2, 0 / 0, math.huge, nil, {} }) do
    setScaling(true, bad, 1.0)
    enemy = { Name = "Melee", MaxHealth = 100, Health = 0 }
    runSetup(enemy, runTable, setupArgs)
    assert(enemy.MaxHealth == 100 and enemy.Health == 100, "bad health multiplier must not scale")
    assert(enemy.CoopHealthScaled == nil, "bad health multiplier must not mark enemy")
end

-- Missing EnemyScaling table is safe
config.EnemyScaling = nil
enemy = { Name = "Melee", MaxHealth = 100, Health = 0 }
runSetup(enemy, runTable, setupArgs)
assert(enemy.MaxHealth == 100 and enemy.Health == 100, "missing scaling table must not scale")
config.EnemyScaling = {
    Enabled = false,
    EnemyHealthMultiplier = 1.0,
    EnemyDamageMultiplier = 1.0,
}

-- SetupEnemyObject missing at InitHooks: no error and no hook registered
SetupEnemyObject = nil
local wrapped2 = {}
enemyModules["../HookUtils.lua"] = {
    wrap = function(name, handler) wrapped2[name] = handler end,
    onPreFunction = function() end,
    onPostFunction = function() end,
    replace = function() end,
}
ModRequire = function(path)
    local m = enemyModules[path]
    if not m then error("unexpected ModRequire: " .. tostring(path)) end
    return m
end
local EnemyAiHooks2 = H.load("game/scripts/hooks/EnemyAiHooks.lua")
EnemyAiHooks2.InitHooks()
assert(wrapped2.SetupEnemyObject == nil, "missing SetupEnemyObject must not be wrapped")

-- ---------- Enemy damage scaling (DamageHooks.OnHit) ----------
setScaling(false, 1.0, 1.0)
local hero1 = { ObjectId = 40001 }
local hero2 = { ObjectId = 40002 }
local funCalls = {}
local heroCtxCalls = {}
local healthUiUpdates = 0
local secondUiUpdates = 0
local damageCoop = {
    IsPlayerHero = function(t) return t == hero1 or t == hero2 end,
    GetHero = function(id)
        if id == 1 then return hero1 elseif id == 2 then return hero2 end
    end,
    GetMainHero = function() return hero1 end,
    GetHeroByUnit = function() return nil end,
}
local damageModules = {
    ["../CoopPlayers.lua"] = damageCoop,
    ["../HeroContext.lua"] = {
        RunWithHeroContext = function(hero, fn, ...)
            heroCtxCalls[#heroCtxCalls + 1] = hero
            return fn(...)
        end,
    },
    ["../SecondPlayerUI.lua"] = {
        UpdateHealthUI = function() secondUiUpdates = secondUiUpdates + 1 end,
    },
    ["../HeroContextWrapper.lua"] = { WrapTriggerHero = function() end },
    ["../HookUtils.lua"] = {
        wrap = function() end,
    },
    ["../config.lua"] = config,
    ["../ScalingUtils.lua"] = ScalingUtils,
}
ModRequire = function(path)
    local m = damageModules[path]
    if not m then error("unexpected ModRequire: " .. tostring(path)) end
    return m
end
local capturedHandler = nil
OnHit = function(args) capturedHandler = args[1] end
OnProjectileDeath = function() end
UpdateHealthUI = function() healthUiUpdates = healthUiUpdates + 1 end
ActiveEnemies = {}
H.load("game/scripts/hooks/DamageHooks.lua")
assert(type(OnHit) == "function", "OnHit must be wrapped")
OnHit({
    function(triggerArgs)
        funCalls[#funCalls + 1] = triggerArgs
    end,
})
assert(type(capturedHandler) == "function", "OnHit handler must be registered")

local enemy1 = { ObjectId = 50001, Name = "Melee" }
ActiveEnemies = { [50001] = enemy1 }

local function resetCounters()
    funCalls = {}
    heroCtxCalls = {}
    healthUiUpdates = 0
    secondUiUpdates = 0
end

local function hit(attacker, victim, damage)
    local triggerArgs = {
        AttackerTable = attacker,
        TriggeredByTable = victim,
        DamageAmount = damage,
    }
    capturedHandler(triggerArgs)
    return triggerArgs
end

-- Disabled: enemy damage is not scaled
setScaling(false, 1.0, 2.0)
resetCounters()
local t = hit(enemy1, hero1, 20)
assert(t.DamageAmount == 20, "disabled: enemy damage must not change")
assert(#funCalls == 1 and funCalls[1] == t, "disabled: original handler must run")
assert(heroCtxCalls[1] == hero1, "disabled: victim context must run")
assert(healthUiUpdates == 1, "disabled: player 1 health UI must update")

-- Enabled but multiplier 1.0: no change
setScaling(true, 1.0, 1.0)
resetCounters()
t = hit(enemy1, hero1, 20)
assert(t.DamageAmount == 20, "1.0 multiplier: enemy damage must not change")

-- Enemy -> player 1 with 1.5 multiplier
setScaling(true, 1.0, 1.5)
resetCounters()
t = hit(enemy1, hero1, 20)
assert(t.DamageAmount == 30, "enemy damage to P1 must be 30, got " .. tostring(t.DamageAmount))
assert(#funCalls == 1 and heroCtxCalls[1] == hero1, "P1 context must run")
assert(healthUiUpdates == 1 and secondUiUpdates == 0, "P1 UI must update")

-- Enemy -> player 2 with 1.5 multiplier
resetCounters()
t = hit(enemy1, hero2, 20)
assert(t.DamageAmount == 30, "enemy damage to P2 must be 30, got " .. tostring(t.DamageAmount))
assert(#funCalls == 1 and heroCtxCalls[1] == hero2, "P2 context must run")
assert(secondUiUpdates == 1 and healthUiUpdates == 0, "P2 UI must update")

-- Player -> enemy is never scaled by enemy scaling
setScaling(true, 2.0, 2.0)
resetCounters()
local enemyVictim = { ObjectId = 50002, Name = "Melee" }
ActiveEnemies[50002] = enemyVictim
t = hit(hero1, enemyVictim, 20)
assert(t.DamageAmount == 20, "player damage to enemy must not scale, got " .. tostring(t.DamageAmount))
assert(#funCalls == 1 and heroCtxCalls[1] == hero1, "attacker context must run")
assert(enemyVictim.CoopLastAttackerId == hero1.ObjectId, "last attacker must still be recorded")

-- PvP is still disabled and not scaled
resetCounters()
t = hit(hero1, hero2, 20)
assert(t.DamageAmount == 20, "PvP damage must stay unchanged")
assert(#funCalls == 0, "PvP must not call the handler")

-- Non-enemy attacker (not in ActiveEnemies), nil attacker and mismatched enemy table are not scaled
resetCounters()
local obstacle = { ObjectId = 60001, Name = "Trap" }
t = hit(obstacle, hero1, 20)
assert(t.DamageAmount == 20, "non-enemy attacker must not scale")
assert(#funCalls == 1, "non-enemy attacker must still run the handler")

resetCounters()
t = hit(nil, hero1, 20)
assert(t.DamageAmount == 20, "nil attacker must not scale")
assert(#funCalls == 1, "nil attacker must still run the handler")

resetCounters()
local fakeEnemy = { ObjectId = 50001, Name = "Fake" }
t = hit(fakeEnemy, hero1, 20)
assert(t.DamageAmount == 20, "table that is not the active enemy must not scale")
assert(#funCalls == 1, "fake enemy hit must still run the handler")

-- Zero damage stays zero; non-number damage is ignored safely
resetCounters()
t = hit(enemy1, hero1, 0)
assert(t.DamageAmount == 0, "zero damage must stay zero")
resetCounters()
t = hit(enemy1, hero1, nil)
assert(t.DamageAmount == nil, "nil damage must stay nil")
assert(#funCalls == 1, "handler must still run for nil damage")

-- Invalid damage multipliers fall back to 1
for _, bad in ipairs({ "2", 0, -1, 0 / 0, math.huge, nil, {} }) do
    setScaling(true, 1.0, bad)
    resetCounters()
    t = hit(enemy1, hero1, 20)
    assert(t.DamageAmount == 20, "bad damage multiplier must not scale, got " .. tostring(t.DamageAmount))
end

-- Missing EnemyScaling table is safe
config.EnemyScaling = nil
resetCounters()
t = hit(enemy1, hero1, 20)
assert(t.DamageAmount == 20, "missing scaling table must not scale enemy damage")
config.EnemyScaling = {
    Enabled = false,
    EnemyHealthMultiplier = 1.0,
    EnemyDamageMultiplier = 1.0,
}

print("PASS 01_enemy_scaling")
