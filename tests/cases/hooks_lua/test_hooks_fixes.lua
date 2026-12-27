-- Standalone tests for the Lua hook fixes.
-- Run from any directory with the bundled Lua 5.2.2 interpreter.

local scriptPath = debug.getinfo(1, "S").source:sub(2)
local root = scriptPath:match("^(.*)/tests/cases/hooks_lua/[^/]+$") or "."
local function script(name)
    return root .. "/game/scripts/" .. name
end

local ScalingUtils = dofile(script("ScalingUtils.lua"))
GetDisplayName = function(args)
    if not args then return "" end
    if args.Text == "LootShared_NoAlternative" then
        return "Cannot spawn a loot for a player. Cannot choose alternative hero"
    elseif args.Text == "LootShared_AllDead" then
        return "Cannot spawn a loot for a player. All players are dead"
    end
    return tostring(args.Text)
end

local passed = 0
local function test(name, fn)
    fn()
    passed = passed + 1
    print("ok - " .. name)
end

local function checkSyntax(name)
    local chunk, err = loadfile(script(name))
    assert(chunk ~= nil, "syntax error in " .. name .. ": " .. tostring(err))
end

test("all modified scripts have valid Lua syntax", function()
    checkSyntax("hooks/EnemyAiHooks.lua")
    checkSyntax("loot/LootShared.lua")
    checkSyntax("hooks/DamageHooks.lua")
    checkSyntax("hooks/MenuHooks.lua")
    checkSyntax("hooks/ResourceLoadingHooks.lua")
    checkSyntax("CombinedTraitsUI.lua")
    checkSyntax("SecondPlayerUI.lua")
    checkSyntax("hooks/WeaponHooks.lua")
    checkSyntax("hooks/RunHooks.lua")
end)

test("EnemyAiHooks: nil hero is skipped and LoadPackages uses Name", function()
    local wrapped = {}
    local coop = {}
    local defaultHero = { ObjectId = 40000, IsDead = false }
    local hero2 = { ObjectId = 40002, IsDead = false }
    local heroCtx = {
        RunWithHeroContextReturn = function(hero, fn, ...) return fn(...) end,
        GetDefaultHero = function() return defaultHero end,
    }
    local moduleStubs = {
        ["../CoopPlayers.lua"] = coop,
        ["../HookUtils.lua"] = {
            wrap = function(n, f) wrapped[n] = f end,
            onPreFunction = function() end,
            replace = function() end,
        },
        ["../HeroContext.lua"] = heroCtx,
        ["../HeroContextProxyStore.lua"] = { Get = function() return nil end },
        ["../TableUtils.lua"] = { copyTo = function() end },
        ["../ScalingUtils.lua"] = ScalingUtils,
    }
    ModRequire = function(path)
        local m = moduleStubs[path]
        if not m then error("unexpected ModRequire: " .. tostring(path)) end
        return m
    end
    local EnemyAiHooks = dofile(script("hooks/EnemyAiHooks.lua"))
    EnemyAiHooks.InitHooks()

    -- getNearestHero: player 1 has no hero, player 2 has one
    coop.GetPlayersCount = function() return 2 end
    coop.GetHero = function(id)
        if id == 1 then return nil end
        if id == 2 then return hero2 end
    end
    GetDistance = function(args)
        assert(args.Id ~= nil and args.DestinationId ~= nil, "GetDistance needs valid ids")
        return 5
    end
    assert(EnemyAiHooks.getNearestHero(999) == hero2, "must pick the living hero with an object")

    -- getNearestHero: both heroes missing -> default hero fallback
    coop.GetHero = function() return nil end
    assert(EnemyAiHooks.getNearestHero(999) == defaultHero, "must fall back to default hero")

    -- getNearestHero: dead hero skipped, living hero chosen
    local hero1 = { ObjectId = 40001, IsDead = true }
    coop.GetHero = function(id)
        if id == 1 then return hero1 end
        if id == 2 then return hero2 end
    end
    assert(EnemyAiHooks.getNearestHero(999) == hero2, "dead hero must be skipped")

    -- SelectTheseusGodHook: single package name must use LoadPackages{ Name = ... }
    local loadCalls = {}
    CurrentRun = { LootTypeHistory = {} }
    LootData = {
        ArtemisUpgrade = { GodLoot = true },
        ZeusUpgrade = { GodLoot = true },
    }
    IsGameStateEligible = function() return true end
    GetRandomValue = function(list) return list[1] end
    LoadPackages = function(args) loadCalls[#loadCalls + 1] = args end
    local enemy = {}
    EnemyAiHooks.SelectTheseusGodHook(enemy)
    assert(enemy.TheseusGodName ~= nil, "god name must be set on the enemy")
    assert(#loadCalls == 1, "expected one LoadPackages call")
    assert(loadCalls[1].Name == enemy.TheseusGodName, "LoadPackages must get Name as a string")
    assert(loadCalls[1].Names == nil, "LoadPackages must not get a string in Names")
end)

test("LootShared: SpawnRoomReward handles missing or dead heroes safely", function()
    local hero1 = { ObjectId = 40001, IsDead = false }
    local hero2 = { ObjectId = 40002, IsDead = false }
    local hero3 = { ObjectId = 40003, IsDead = false }
    local deadHero = { ObjectId = 40009, IsDead = true }
    local heroesById = {}
    local alive = {}
    local nextIndex = nil
    local awaitCall = nil
    local debugMessages = {}
    local coop = {
        GetHero = function(id) return heroesById[id] end,
        GetAliveHeroes = function() return alive end,
    }
    ModRequire = function(path)
        if path == "../HeroContext.lua" then
            return {
                RunWithHeroContextAwait = function(hero, fn, ...)
                    awaitCall = { hero = hero, fn = fn, args = { ... } }
                end,
            }
        elseif path == "../CoopPlayers.lua" then
            return coop
        elseif path == "../HeroContextProxyStore.lua" then
            return {}
        elseif path == "LootQuery.lua" then
            return { UseNextHeroForLoot = function() return nextIndex end }
        end
        error("unexpected ModRequire: " .. tostring(path))
    end
    DebugPrint = function(args) debugMessages[#debugMessages + 1] = args.Text end
    local LootShared = dofile(script("loot/LootShared.lua"))

    local function run(expectedHero, setup)
        awaitCall, nextIndex = nil, nil
        local baseCalls = {}
        local eventSource, args = { Name = "event" }, { Id = 1 }
        local function baseFun(...) baseCalls[#baseCalls + 1] = { ... } end
        setup()
        LootShared.SpawnRoomReward(baseFun, eventSource, args)
        if expectedHero then
            assert(awaitCall ~= nil, "expected a hero context call")
            assert(awaitCall.hero == expectedHero, "wrong hero for loot spawn")
            assert(awaitCall.fn == baseFun, "baseFun must run in hero context")
            assert(awaitCall.args[1] == eventSource and awaitCall.args[2] == args, "args must pass through")
            assert(#baseCalls == 0, "baseFun must not run outside the hero context")
        else
            assert(awaitCall == nil, "no hero context call expected")
            assert(#baseCalls == 1 and baseCalls[1][1] == eventSource and baseCalls[1][2] == args,
                "baseFun fallback must run once with original args")
        end
    end

    -- a) Predefined living player
    heroesById = { [1] = hero1 }
    alive = { hero1, hero2 }
    run(hero1, function()
        CurrentRun = { Hero = hero1, CurrentRoom = { CoopModPlayerId = 1 } }
    end)

    -- b) No predefined player, no CurrentRun.Hero, but a living hero exists
    heroesById = {}
    alive = { hero2 }
    run(hero2, function()
        CurrentRun = { Hero = nil, CurrentRoom = {} }
    end)

    -- c) CurrentRun.Hero dead, no predefined player
    heroesById = {}
    alive = { hero2 }
    run(hero2, function()
        CurrentRun = { Hero = deadHero, CurrentRoom = {} }
    end)

    -- d) Predefined dead player, alternative living hero chosen
    heroesById = { [1] = deadHero, [2] = hero2 }
    alive = { hero2 }
    run(hero2, function()
        nextIndex = 2
        CurrentRun = { Hero = hero1, CurrentRoom = { CoopModPlayerId = 1 } }
    end)

    -- e) Predefined dead player, alternative index resolves to no hero -> first alive hero
    heroesById = { [1] = deadHero }
    alive = { hero3 }
    run(hero3, function()
        nextIndex = 2
        CurrentRun = { Hero = hero1, CurrentRoom = { CoopModPlayerId = 1 } }
    end)

    -- f) Predefined dead player, no alternative index -> fallback to baseFun with debug message
    heroesById = { [1] = deadHero }
    alive = { hero2 }
    debugMessages = {}
    run(nil, function()
        nextIndex = nil
        CurrentRun = { Hero = hero1, CurrentRoom = { CoopModPlayerId = 1 } }
    end)
    assert(#debugMessages == 1, "expected one debug message")
    assert(debugMessages[1]:find("alternative", 1, true), "debug message must explain missing alternative")

    -- g) No hero and no living heroes -> fallback with debug message
    heroesById = {}
    alive = {}
    debugMessages = {}
    run(nil, function()
        CurrentRun = { Hero = nil, CurrentRoom = {} }
    end)
    assert(#debugMessages == 1, "expected one debug message")
    assert(debugMessages[1]:find("All players are dead", 1, true), "debug message must explain all dead")
end)

test("DamageHooks: player attack with nil victim does not error", function()
    local hero1 = { ObjectId = 40001 }
    local hero2 = { ObjectId = 40002 }
    local heroCtxCalls = {}
    local coop = {
        IsPlayerHero = function(t) return t == hero1 or t == hero2 end,
        GetHero = function(id) if id == 1 then return hero1 elseif id == 2 then return hero2 end end,
        GetMainHero = function() return hero1 end,
        GetHeroByUnit = function() return nil end,
    }
    local config = dofile(script("config.lua"))
    local hookHandlers = {}
    local moduleStubs = {
        ["../CoopPlayers.lua"] = coop,
        ["../HeroContext.lua"] = {
            RunWithHeroContext = function(hero, fn, ...)
                heroCtxCalls[#heroCtxCalls + 1] = hero
                return fn(...)
            end,
        },
        ["../SecondPlayerUI.lua"] = { UpdateHealthUI = function() end },
        ["../HeroContextWrapper.lua"] = { WrapTriggerHero = function() end },
        ["../HookUtils.lua"] = {
            wrap = function(name, fn) hookHandlers[name] = fn end,
        },
        ["../config.lua"] = config,
        ["../ScalingUtils.lua"] = ScalingUtils,
    }
    ModRequire = function(path)
        local m = moduleStubs[path]
        if not m then error("unexpected ModRequire: " .. tostring(path)) end
        return m
    end
    local capturedHandler = nil
    OnHit = function(args) capturedHandler = args[1] end
    OnProjectileDeath = function() end
    UpdateHealthUI = function() end
    dofile(script("hooks/DamageHooks.lua"))
    assert(type(OnHit) == "function", "OnHit must be wrapped")

    local funCalls = {}
    local fun = function(triggerArgs) funCalls[#funCalls + 1] = triggerArgs end
    OnHit({ fun })
    assert(type(capturedHandler) == "function", "OnHit handler must be registered")

    -- Player attacker, nil victim (for example a projectile hitting a wall)
    local triggerArgs = { AttackerTable = hero1, TriggeredByTable = nil, DamageAmount = 10 }
    capturedHandler(triggerArgs)
    assert(#funCalls == 1 and funCalls[1] == triggerArgs, "fun must run once for the attacker")
    assert(#heroCtxCalls == 1 and heroCtxCalls[1] == hero1, "fun must run in attacker context")
    assert(triggerArgs.CoopLastAttackerId == nil, "nil victim must not be modified")

    -- Player attacker with non-player victim still records last attacker
    local victim = { ObjectId = 50001 }
    local triggerArgs2 = { AttackerTable = hero1, TriggeredByTable = victim }
    capturedHandler(triggerArgs2)
    assert(victim.CoopLastAttackerId == hero1.ObjectId, "last attacker must be recorded on the victim")

    -- Player victim (player 2) gets hero context and second UI update
    local secondUiUpdates = 0
    moduleStubs["../SecondPlayerUI.lua"].UpdateHealthUI = function() secondUiUpdates = secondUiUpdates + 1 end
    coop.IsPlayerHero = function(t) return t == hero1 or t == hero2 end
    local triggerArgs3 = { AttackerTable = { ObjectId = 60001 }, TriggeredByTable = hero2 }
    local before = #funCalls
    capturedHandler(triggerArgs3)
    assert(#funCalls == before + 1 and heroCtxCalls[#heroCtxCalls] == hero2, "victim context must run")
    assert(secondUiUpdates == 1, "player 2 health UI must update")
end)

test("MenuHooks: unknown hero context falls back to player 1", function()
    local currentHero = nil
    local switched = {}
    local moduleStubs = {
        ["../CoopPlayers.lua"] = {
            GetPlayerByHero = function(hero)
                if hero == "hero1" then return 1 elseif hero == "hero2" then return 2 end
            end,
        },
        ["../HeroContext.lua"] = { GetCurrentHeroContext = function() return currentHero end },
        ["../HookUtils.lua"] = {
            wrap = function() end,
            onPreFunctionOnce = function() end,
        },
        ["../CoopControl.lua"] = {
            SwitchControlForMenu = function(playerId) switched[#switched + 1] = playerId end,
        },
        ["../HeroEx.lua"] = { GetGiftAndAssist = function() return nil, nil end },
        ["../TwoPlayerLog.lua"] = { Log = function() end },
    }
    ModRequire = function(path)
        local m = moduleStubs[path]
        if not m then error("unexpected ModRequire: " .. tostring(path)) end
        return m
    end
    local originalCalls = {}
    TestUiFun = function(...) originalCalls[#originalCalls + 1] = { ... } end
    local MenuHooks = dofile(script("hooks/MenuHooks.lua"))
    MenuHooks.HookUiControl("TestUiFun")
    assert(TestUiFun ~= nil, "TestUiFun must be replaced")

    currentHero = nil
    TestUiFun("a")
    assert(switched[1] == 1, "unknown context must fall back to player 1, got " .. tostring(switched[1]))
    assert(originalCalls[1][1] == "a", "original UI function must still run")

    currentHero = "hero2"
    TestUiFun("b")
    assert(switched[2] == 2, "known hero context must use its player id")
    assert(originalCalls[2][1] == "b", "original UI function must run for player 2")
end)

test("CombinedTraitsUI: AddHeroTraits handles duplicate names and nil rarity", function()
    local rarityValues = { Common = 1, Rare = 2, Epic = 3 }
    local added = {}
    AreTraitsIdentical = function(traitA, traitB)
        assert(type(traitA) == "table" and traitA.Name ~= nil, "traitA must be a trait table")
        assert(type(traitB) == "table" and traitB.Name ~= nil,
            "traitB must be a trait table, not an array")
        if traitA.ForBoonInfo or traitB.ForBoonInfo then
            return false
        end
        return traitA.Name == traitB.Name
    end
    GetRarityValue = function(rarity)
        assert(rarity ~= nil, "GetRarityValue must not be called with nil")
        return rarityValues[rarity] or 0
    end
    TraitUIAdd = function(trait) added[#added + 1] = trait end
    GetNumHiddenTraits = function() return 0 end
    UpdateAdditionalTraitHint = function() end
    FadeObstacleIn = function() end
    HideObstacle = function() end
    ScreenAnchors = { AdditionalTraitHint = 1 }
    CombatUI = { FadeInDuration = 1, FadeDistance = { Trait = 1 }, TraitFadeDuration = 1 }

    ModRequire = function(path)
        if path == "CoopPlayers.lua" then
            return { GetMainHero = function() return { ObjectId = 40000 } end }
        end
        error("unexpected ModRequire: " .. tostring(path))
    end
    local CombinedTraitsUI = dofile(script("CombinedTraitsUI.lua"))

    local zeusCommon1 = { Name = "ZeusBoon", Rarity = "Common" }
    local zeusCommon2 = { Name = "ZeusBoon", Rarity = "Common" }
    local zeusRare = { Name = "ZeusBoon", Rarity = "Rare" }
    local athenaRare = { Name = "AthenaBoon", Rarity = "Rare" }
    local noRarity1 = { Name = "NoRarityTrait" }
    local noRarity2 = { Name = "NoRarityTrait" }
    local duo1 = { Name = "DuoBoon", ForBoonInfo = true }
    local duo2 = { Name = "DuoBoon", ForBoonInfo = true }
    local hero = {
        Traits = {
            zeusCommon1, zeusCommon2, zeusRare, athenaRare,
            noRarity1, noRarity2, duo1, duo2,
        },
    }
    CurrentRun = { Hero = hero, EnemyUpgrades = {} }

    CombinedTraitsUI.AddHeroTraits(hero)

    local function contains(trait)
        for _, addedTrait in ipairs(added) do
            if addedTrait == trait then return true end
        end
        return false
    end

    assert(#added == 5, "expected 5 visible traits, got " .. #added)
    assert(contains(zeusRare), "highest rarity ZeusBoon must be shown")
    assert(not contains(zeusCommon1) and not contains(zeusCommon2), "lower rarity duplicates must be hidden")
    assert(contains(athenaRare), "unique trait must be shown")
    assert(contains(duo1) and contains(duo2), "non-identical traits with the same name must both be shown")
    local noRarityCount = (contains(noRarity1) and 1 or 0) + (contains(noRarity2) and 1 or 0)
    assert(noRarityCount == 1, "duplicate traits without rarity must be shown once")
end)

test("SecondPlayerUI: DestroyHealthUI destroys rally, badge and self-stored ammo", function()
    ModRequire = function(path)
        if path == "CoopPlayers.lua" then
            return { GetHero = function() return nil end }
        end
        if path == "AudioRouter.lua" then
            return { Play = function() end }
        end
        error("unexpected ModRequire: " .. tostring(path))
    end
    CombineTables = function(table1, table2)
        if table1 == nil or table2 == nil then return nil end
        local out = {}
        for k, v in pairs(table1) do out[k] = v end
        for _, v in pairs(table2) do table.insert(out, v) end
        return out
    end
    IsEmpty = function(t) return t == nil or next(t) == nil end
    local destroyed = {}
    Destroy = function(args) destroyed[#destroyed + 1] = args end

    local SecondPlayerUi = dofile(script("SecondPlayerUI.lua"))
    local anchors = SecondPlayerUi.ScreenAnchors
    anchors.HealthBack = 1
    anchors.HealthFill = 2
    anchors.HealthFlash = 3
    anchors.HealthRally = 4
    anchors.BadgeId = 5
    anchors.LifePipIds = { 6, 7 }
    anchors.SelfStoredAmmo = { 8, 9 }
    anchors.StoredAmmo = {}

    SecondPlayerUi.DestroyHealthUI()

    assert(#destroyed == 1, "Destroy must be called once")
    local ids = destroyed[1].Ids
    assert(#ids == 9, "expected 9 destroyed ids, got " .. #ids)
    local seen = {}
    for _, id in ipairs(ids) do
        assert(seen[id] == nil, "duplicate id " .. tostring(id))
        seen[id] = true
    end
    for id = 1, 9 do
        assert(seen[id], "missing id " .. id)
    end
    assert(anchors.HealthBack == nil and anchors.HealthFill == nil and anchors.HealthFlash == nil,
        "basic health anchors must be cleared")
    assert(anchors.HealthRally == nil and anchors.BadgeId == nil, "rally and badge anchors must be cleared")
    assert(anchors.LifePipIds == nil, "life pips must be cleared")
    assert(anchors.SelfStoredAmmo == nil, "self-stored ammo anchors must be cleared")

    -- Only one anchor, no pip list and no ammo list: still destroyed without errors
    destroyed = {}
    anchors.HealthBack = 11
    SecondPlayerUi.DestroyHealthUI()
    assert(#destroyed == 1 and #destroyed[1].Ids == 1 and destroyed[1].Ids[1] == 11,
        "single anchor must be destroyed")

    -- Nothing to destroy: Destroy must not be called
    destroyed = {}
    SecondPlayerUi.DestroyHealthUI()
    assert(#destroyed == 0, "empty state must not call Destroy")
end)

test("WeaponHooks: PreLoadBinks keeps extra fields and drops Reset only", function()
    local wrapped = {}
    local moduleStubs = {
        ["../CoopPlayers.lua"] = { PlayersIterator = function() return ipairs({}) end },
        ["../HookUtils.lua"] = { wrap = function(name, fn) wrapped[name] = fn end },
    }
    ModRequire = function(path)
        local m = moduleStubs[path]
        if not m then error("unexpected ModRequire: " .. tostring(path)) end
        return m
    end
    dofile(script("hooks/WeaponHooks.lua"))
    assert(type(wrapped.PreLoadBinks) == "function", "PreLoadBinks must be wrapped")
    assert(type(wrapped.UnequipWeapon) == "function", "UnequipWeapon must stay wrapped")

    local names = { "BinkA", "BinkB" }
    local input = { Names = names, Cache = "WeaponCache", Reset = true, Extra = "keep" }
    local passed = nil
    local ret = wrapped.PreLoadBinks(function(args)
        passed = args
        return "base-result"
    end, input)
    assert(ret == "base-result", "base return value must pass through")
    assert(passed ~= nil and passed ~= input, "base must get a copied args table")
    assert(passed.Names == names, "Names list must be kept")
    assert(passed.Cache == "WeaponCache", "Cache field must be preserved")
    assert(passed.Extra == "keep", "other fields must be preserved")
    assert(passed.Reset == nil, "Reset must be removed")
    assert(input.Reset == true and input.Extra == "keep" and input.Cache == "WeaponCache",
        "caller args table must not be changed")

    local input2 = { Names = { "BinkC" }, Cache = "OtherCache", Reset = true }
    local passed2 = nil
    wrapped.PreLoadBinks(function(args) passed2 = args end, input2)
    assert(passed2 == input2, "non WeaponCache calls must pass args through unchanged")

    local input3 = { Names = { "BinkD" } }
    local passed3 = nil
    wrapped.PreLoadBinks(function(args) passed3 = args end, input3)
    assert(passed3 == input3, "calls without Cache must pass args through unchanged")
end)

test("ResourceLoadingHooks: DoPatches loads single loot packages with Name", function()
    local wrapped = {}
    local postHandlers = {}
    local coop = { GetPlayersCount = function() return 1 end }
    local moduleStubs = {
        ["../HookUtils.lua"] = {
            wrap = function(name, fn) wrapped[name] = fn end,
            onPostFunction = function(name, fn) postHandlers[name] = fn end,
        },
        ["../HeroContext.lua"] = { RunWithHeroContext = function(hero, fn, ...) return fn(...) end },
        ["../CoopPlayers.lua"] = coop,
        ["../HeroContextProxyStore.lua"] = {
            Get = function()
                return {
                    GetPlayerData = function() return { ArtemisUpgrade = 1 } end,
                }
            end,
        },
    }
    ModRequire = function(path)
        local m = moduleStubs[path]
        if not m then error("unexpected ModRequire: " .. tostring(path)) end
        return m
    end
    local loadCalls = {}
    GameData = { MissingPackages = {} }
    LoadPackages = function(args) loadCalls[#loadCalls + 1] = args end
    local ResourceLoadingHooks = dofile(script("hooks/ResourceLoadingHooks.lua"))
    ResourceLoadingHooks.InitHooks()
    assert(type(postHandlers.DoPatches) == "function", "DoPatches post hook must be registered")
    postHandlers.DoPatches()
    assert(#loadCalls == 1, "expected one LoadPackages call")
    assert(loadCalls[1].Name == "ArtemisUpgrade", "LoadPackages must get Name as a string")
    assert(loadCalls[1].Names == nil, "LoadPackages must not use Names for a single package")

    -- Missing packages must be skipped
    GameData = { MissingPackages = { ArtemisUpgrade = true } }
    loadCalls = {}
    postHandlers.DoPatches()
    assert(#loadCalls == 0, "missing packages must not be loaded")
end)

test("RunHooks: unused entranceFunction local is gone", function()
    local file = assert(io.open(script("hooks/RunHooks.lua"), "r"))
    local text = file:read("*a")
    file:close()
    assert(text:find("local entranceFunction", 1, true) == nil, "unused entranceFunction local must be removed")
end)

print(string.format("ALL %d HOOKS_LUA TESTS PASSED", passed))
