-- EnemyAiHooks.DumbFireAttackWrapHook:
-- TargetId 40000 threads one attack per alive hero with copied weapon data;
-- any other TargetId calls the original function unchanged.
local H = dofile("tests/helpers.lua")

local wrapped = {}
local coopStub = {
    GetAliveHeroes = function() return {} end,
}
ModRequire = function(path)
    if path == "../CoopPlayers.lua" then
        return coopStub
    elseif path == "../HookUtils.lua" then
        return {
            wrap = function(name, fn) wrapped[name] = fn end,
            onPreFunction = function() end,
            replace = function() end,
        }
    end
    return {}
end

local EnemyAiHooks = H.load("game/scripts/hooks/EnemyAiHooks.lua")
EnemyAiHooks.InitHooks()
assert(type(wrapped.DumbFireAttack) == "function", "DumbFireAttack hook was not registered")

local function run(enemy, runTable, weaponData, aliveHeroes)
    coopStub.GetAliveHeroes = function() return aliveHeroes end
    local baseCalls, threadCalls = {}, {}
    local function baseFun(...)
        baseCalls[#baseCalls + 1] = { ... }
        return "base-result"
    end
    DeepCopyTable = function(t)
        local copy = {}
        for k, v in pairs(t) do copy[k] = v end
        return copy
    end
    thread = function(fn, ...)
        threadCalls[#threadCalls + 1] = { fn = fn, args = { ... } }
    end
    local result = wrapped.DumbFireAttack(baseFun, enemy, runTable, weaponData)
    return result, baseCalls, threadCalls
end

local enemy, runTable = { ObjectId = 1 }, {}
local hero1, hero2 = { ObjectId = 40000 }, { ObjectId = 39999 }

-- TargetId 40000 with two alive heroes: two threaded attacks, no direct call.
local weaponData = { TargetId = 40000, Damage = 10 }
local result, base, threads = run(enemy, runTable, weaponData, { hero1, hero2 })
assert(#base == 0, "TargetId 40000: baseFun must not be called directly")
assert(#threads == 2, "TargetId 40000: expected 2 threaded attacks, got " .. #threads)
assert(threads[1].args[1] == enemy and threads[1].args[2] == runTable, "TargetId 40000: first args")
assert(threads[1].args[3].TargetId == 40000, "TargetId 40000: first copied target")
assert(threads[2].args[3].TargetId == 39999, "TargetId 40000: second copied target")
assert(threads[1].args[3] ~= weaponData and threads[2].args[3] ~= weaponData, "TargetId 40000: copies expected")
assert(weaponData.TargetId == 40000, "TargetId 40000: original weapon data must stay unchanged")

-- Other target: original call with the same arguments and return value.
local otherData = { TargetId = 39999, Damage = 10 }
result, base, threads = run(enemy, runTable, otherData, { hero1, hero2 })
assert(result == "base-result", "TargetId 39999: return value lost")
assert(#threads == 0, "TargetId 39999: no threaded calls expected")
assert(#base == 1, "TargetId 39999: baseFun must be called once")
assert(base[1][1] == enemy and base[1][2] == runTable and base[1][3] == otherData, "TargetId 39999: args must pass through")

-- TargetId 40000 with no alive heroes: nothing happens.
result, base, threads = run(enemy, runTable, { TargetId = 40000 }, {})
assert(#base == 0 and #threads == 0, "TargetId 40000 with no heroes: no calls expected")

-- Other target with one alive hero: still a direct call.
result, base, threads = run(enemy, runTable, { TargetId = 39999 }, { hero1 })
assert(#base == 1 and #threads == 0, "TargetId 39999 with one hero: direct call expected")

print("PASS 01_dumb_fire_attack")
