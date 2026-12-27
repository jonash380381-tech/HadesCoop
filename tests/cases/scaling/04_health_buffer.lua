-- Enemy health scaling must also scale HealthBuffer/MaxHealthBuffer armor.
local H = dofile("tests/helpers.lua")

local config = H.load("game/scripts/config.lua")
config.EnemyScaling = { Enabled = true, EnemyHealthMultiplier = 2.0, EnemyDamageMultiplier = 1.0 }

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
assert(type(wrapped.SetupEnemyObject) == "function", "hook registered")

-- Boss with armor: both health and armor scale.
local enemy = { Name = "Boss", MaxHealth = 100, Health = 0, MaxHealthBuffer = 50, HealthBuffer = 40 }
wrapped.SetupEnemyObject(SetupEnemyObject, enemy, {}, {})
assert(enemy.MaxHealth == 200, "MaxHealth scaled")
assert(enemy.Health == 200, "Health scaled")
assert(enemy.MaxHealthBuffer == 100, "MaxHealthBuffer scaled, got " .. tostring(enemy.MaxHealthBuffer))
assert(enemy.HealthBuffer == 80, "HealthBuffer scaled, got " .. tostring(enemy.HealthBuffer))
assert(enemy.CoopHealthScaled == true, "marked")

-- Enemy without armor: no error, health still scales.
local enemy2 = { Name = "Melee", MaxHealth = 100, Health = 0 }
wrapped.SetupEnemyObject(SetupEnemyObject, enemy2, {}, {})
assert(enemy2.MaxHealth == 200 and enemy2.Health == 200, "health scaled")
assert(enemy2.HealthBuffer == nil, "no armor stays nil")

-- Allied summon: neither health nor armor scales.
HeroData = { DefaultHero = { HeroAlliedUnits = { DusaSummon = true } } }
local ally = { Name = "DusaSummon", MaxHealth = 100, Health = 0, MaxHealthBuffer = 50, HealthBuffer = 40 }
wrapped.SetupEnemyObject(SetupEnemyObject, ally, {}, {})
assert(ally.MaxHealth == 100 and ally.MaxHealthBuffer == 50, "ally armor not scaled")
HeroData = nil

print("PASS health buffer scaling")