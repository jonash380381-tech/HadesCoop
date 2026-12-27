local H = dofile("tests/helpers.lua")

local function makeEnv(mult)
    local config = H.load("game/scripts/config.lua")
    config.EnemyScaling = { Enabled = true, EnemyHealthMultiplier = mult, EnemyDamageMultiplier = 1.0 }

    local coopStub = {
        GetAliveHeroes = function() return {} end,
        GetPlayersCount = function() return 2 end,
        GetHero = function() return nil end,
        PlayersIterator = function() return function() return nil end end,
    }
    local defaultHero = { ObjectId = 40000 }
    local wrapped = {}
    local hookStub = { wrap = function(n, h) wrapped[n] = h end, onPreFunction = function() end, onPostFunction = function() end, replace = function() end }
    local enemyModules = {
        ["../CoopPlayers.lua"] = coopStub,
        ["../HookUtils.lua"] = hookStub,
        ["../HeroContext.lua"] = { GetDefaultHero = function() return defaultHero end, RunWithHeroContextReturn = function(h, fn, ...) return fn(...) end },
        ["../HeroContextProxyStore.lua"] = { Get = function() return nil end },
        ["../TableUtils.lua"] = { copyTo = function() end },
        ["../config.lua"] = config,
        ["../ScalingUtils.lua"] = H.load("game/scripts/ScalingUtils.lua"),
    }
    ModRequire = function(path)
        local m = enemyModules[path]
        if not m then error("unexpected ModRequire: " .. tostring(path)) end
        return m
    end
    SetupEnemyObject = function(enemy, run, args) enemy.Health = enemy.MaxHealth; return "r" end
    local EnemyAiHooks = H.load("game/scripts/hooks/EnemyAiHooks.lua")
    EnemyAiHooks.InitHooks()
    return config, wrapped
end

-- 1. Scaling the same enemy twice does not compound.
local config, wrapped = makeEnv(1.5)
local enemy = { Name = "Melee", MaxHealth = 100, Health = 0, MaxHealthBuffer = 40, HealthBuffer = 30 }
wrapped.SetupEnemyObject(SetupEnemyObject, enemy, {}, {})
assert(enemy.MaxHealth == 150 and enemy.Health == 150, "first scale")
assert(enemy.MaxHealthBuffer == 60 and enemy.HealthBuffer == 45, "first armor scale")
wrapped.SetupEnemyObject(SetupEnemyObject, enemy, {}, {})
assert(enemy.MaxHealth == 150 and enemy.Health == 150, "second scale must not compound health")
assert(enemy.MaxHealthBuffer == 60 and enemy.HealthBuffer == 45, "second scale must not compound armor")

-- 2. Zero, nil, missing MaxHealth and HealthBuffer: no crash, no scaling, no mark.
local function badMaxCase(badMax)
    local c, w = makeEnv(2.0)
    local e = { Name = "Melee", MaxHealth = badMax, Health = 5, MaxHealthBuffer = 10, HealthBuffer = 8 }
    w.SetupEnemyObject(SetupEnemyObject, e, {}, {})
    assert(e.MaxHealth == badMax, "bad MaxHealth stays: " .. tostring(badMax))
    assert(e.CoopHealthScaled == nil, "bad MaxHealth not marked")
end
for _, v in ipairs({ 0, -5, nil, false, "100" }) do badMaxCase(v) end

-- Missing HealthBuffer: health scales, armor stays nil.
local c, w = makeEnv(2.0)
local e = { Name = "Melee", MaxHealth = 100, Health = 0 }
w.SetupEnemyObject(SetupEnemyObject, e, {}, {})
assert(e.MaxHealth == 200 and e.Health == 200, "health scales without armor")
assert(e.HealthBuffer == nil and e.MaxHealthBuffer == nil, "missing armor stays nil")

-- Armor with zero value: not scaled (guarded by > 0).
local c2, w2 = makeEnv(2.0)
local e2 = { Name = "Melee", MaxHealth = 100, Health = 0, MaxHealthBuffer = 0, HealthBuffer = 0 }
w2.SetupEnemyObject(SetupEnemyObject, e2, {}, {})
assert(e2.MaxHealth == 200, "health scales")
assert(e2.MaxHealthBuffer == 0 and e2.HealthBuffer == 0, "zero armor not scaled")

-- 3. Respawn: a new enemy instance scales fresh.
local c3, w3 = makeEnv(1.5)
local first = { Name = "Melee", MaxHealth = 100, Health = 0 }
w3.SetupEnemyObject(SetupEnemyObject, first, {}, {})
assert(first.MaxHealth == 150, "first instance scaled")
local respawn = { Name = "Melee", MaxHealth = 100, Health = 0 }
w3.SetupEnemyObject(SetupEnemyObject, respawn, {}, {})
assert(respawn.MaxHealth == 150 and respawn.CoopHealthScaled == true, "respawn scales fresh")

-- 4. Difficulty change mid-fight: new multiplier applies to newly created enemies.
local c4, w4 = makeEnv(1.5)
local oldEnemy = { Name = "Melee", MaxHealth = 100, Health = 0 }
w4.SetupEnemyObject(SetupEnemyObject, oldEnemy, {}, {})
assert(oldEnemy.MaxHealth == 150, "old multiplier applied")
-- change multiplier
c4.EnemyScaling.EnemyHealthMultiplier = 2.0
local newEnemy = { Name = "Melee", MaxHealth = 100, Health = 0 }
w4.SetupEnemyObject(SetupEnemyObject, newEnemy, {}, {})
assert(newEnemy.MaxHealth == 200, "new multiplier applied to new enemy, got " .. tostring(newEnemy.MaxHealth))

print("PASS compounding protection")