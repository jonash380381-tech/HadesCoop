-- SaveHooks.SaveWrapper cleanup and restoration for both heroes alive,
-- P1 dead, P2 dead, and errors during setup, save, or cleanup.
local H = dofile("tests/helpers.lua")

local function newProxy(data)
    local proxy = {
        raw = {},
        data = data or {},
        moved = 0,
        cleaned = 0,
        moveCalls = {},
        moveError = nil,
        cleanError = nil,
    }
    function proxy:MovePlayerDataToProxy(playerId)
        self.moved = self.moved + 1
        self.moveCalls[#self.moveCalls + 1] = playerId
        for key, value in pairs(self.data) do
            rawset(self.raw, key, value)
        end
        if self.moveError then
            error(self.moveError, 0)
        end
    end
    function proxy:CleanProxyTable()
        self.cleaned = self.cleaned + 1
        if self.cleanError then
            error(self.cleanError, 0)
        end
        for key in pairs(self.raw) do
            rawset(self.raw, key, nil)
        end
    end
    return proxy
end

local store = {}
local coopStub = {
    mainHero = nil,
    firstAliveHero = nil,
    firstAliveCalls = 0,
}
coopStub.GetMainHero = function() return coopStub.mainHero end
coopStub.GetFirstAliveHero = function()
    coopStub.firstAliveCalls = coopStub.firstAliveCalls + 1
    return coopStub.firstAliveHero
end

local hookStub = { wrapped = {}, pre = {} }
hookStub.wrap = function(name, fn) hookStub.wrapped[name] = fn end
hookStub.onPreFunction = function(name, fn) hookStub.pre[name] = fn end

local modules = {
    ["../CoopPlayers.lua"] = coopStub,
    ["../HookUtils.lua"] = hookStub,
    ["../HeroContextProxyStore.lua"] = {
        Iterator = function() return pairs(store) end,
    },
}
ModRequire = function(path)
    local module = modules[path]
    if not module then
        error("unexpected ModRequire in SaveHooks: " .. tostring(path))
    end
    return module
end

local SaveHooks = H.load("game/scripts/hooks/SaveHooks.lua")
SaveHooks.InitHooks()
assert(hookStub.wrapped.Save == SaveHooks.SaveWrapper, "InitHooks must wrap Save")
assert(hookStub.pre.DoPatches == SaveHooks.DoPatchesPreHook, "InitHooks must hook DoPatches")

local debugCalls, locationCalls, recordCalls

local function setup(mainHero, firstAliveHero)
    coopStub.mainHero = mainHero
    coopStub.firstAliveHero = firstAliveHero
    coopStub.firstAliveCalls = 0
    store = {}
    debugCalls, locationCalls, recordCalls = {}, {}, {}
    DebugPrint = function(args) debugCalls[#debugCalls + 1] = args and args.Text end
    GetDisplayName = function(args)
        if args and args.Text == "SaveHooks_NotSaved" then
            return "COOP: The game wasn't saved"
        end
        return args and tostring(args.Text) or ""
    end
    GetLocation = function(args)
        locationCalls[#locationCalls + 1] = args
        return { Id = args.Id, Name = "SavedLocation" }
    end
    RecordObjectState = function(room, objectId, key, value)
        recordCalls[#recordCalls + 1] = { room = room, objectId = objectId, key = key, value = value }
    end
end

local function assertCleanedFields(prefix)
    assert(rawget(CurrentRun, "Hero") == nil, prefix .. ": raw CurrentRun.Hero must be nil")
    assert(rawget(CurrentRun, "CoopWorkaroundMainHero") == nil, prefix .. ": workaround field must be cleared")
end

local room = { Name = "TestRoom" }
local aliveP1 = { ObjectId = 40000, IsDead = false }
local aliveP2 = { ObjectId = 39999, IsDead = false }
local deadP1 = { ObjectId = 40000, IsDead = true }
local deadP2 = { ObjectId = 39999, IsDead = true }

-- 1. Both heroes alive: save runs as main hero, player 1 proxy data is moved and cleaned.
setup(aliveP1, aliveP2)
CurrentRun = { CurrentRoom = room }
local p1 = newProxy({ BoonA = 1 })
local p2 = newProxy({ BoonB = 2 })
store["LootTypeHistory"] = p1
store["Other"] = p2
local seen = {}
SaveHooks.SaveWrapper(function()
    seen.hero = CurrentRun.Hero
    seen.workaround = CurrentRun.CoopWorkaroundMainHero
    seen.p1 = p1.raw.BoonA
    seen.p2 = p2.raw.BoonB
end)
assert(seen.hero == aliveP1, "both alive: save must run as main hero")
assert(seen.workaround == nil, "both alive: no death workaround during save")
assert(seen.p1 == 1 and seen.p2 == 2, "both alive: player 1 proxy data must be moved before save")
for _, proxy in ipairs({ p1, p2 }) do
    assert(next(proxy.raw) == nil, "both alive: proxy raw data must be cleaned")
    assert(proxy.moved == 1 and proxy.cleaned == 1, "both alive: proxy moved and cleaned once")
    assert(proxy.moveCalls[1] == 1, "both alive: player 1 data must be moved")
end
assertCleanedFields("both alive")
assert(#debugCalls == 0, "both alive: no failure log")
assert(#locationCalls == 0 and #recordCalls == 0, "both alive: no death workaround calls")
assert(coopStub.firstAliveCalls == 0, "both alive: first alive hero must not be queried")

-- 2. Player 1 dead: save runs as the alive hero, the dead hero location is recorded.
setup(deadP1, aliveP2)
CurrentRun = { CurrentRoom = room }
p1 = newProxy({ BoonA = 3 })
store["LootTypeHistory"] = p1
seen = {}
SaveHooks.SaveWrapper(function()
    seen.hero = CurrentRun.Hero
    seen.workaround = CurrentRun.CoopWorkaroundMainHero
    seen.p1 = p1.raw.BoonA
end)
assert(seen.hero == aliveP2, "P1 dead: save must run as the alive hero")
assert(seen.workaround == deadP1, "P1 dead: workaround must point to the dead main hero")
assert(seen.p1 == 3, "P1 dead: player 1 proxy data must still be moved")
assert(coopStub.firstAliveCalls == 1, "P1 dead: alive hero must be looked up once")
assert(#locationCalls == 1 and locationCalls[1].Id == aliveP2.ObjectId, "P1 dead: alive hero location must be fetched")
assert(#recordCalls == 1, "P1 dead: location must be recorded once")
assert(recordCalls[1].room == room, "P1 dead: location recorded in current room")
assert(recordCalls[1].objectId == deadP1.ObjectId, "P1 dead: location recorded for the dead hero")
assert(recordCalls[1].key == "Location", "P1 dead: recorded key must be Location")
assert(recordCalls[1].value.Id == aliveP2.ObjectId, "P1 dead: recorded location must be the alive hero location")
assert(next(p1.raw) == nil and p1.moved == 1 and p1.cleaned == 1, "P1 dead: proxy data cleaned")
assertCleanedFields("P1 dead")
assert(#debugCalls == 0, "P1 dead: no failure log")

-- 3. Player 2 dead: normal save as main hero, no death workaround.
setup(aliveP1, aliveP2)
assert(deadP2.IsDead == true)
CurrentRun = { CurrentRoom = room }
p1 = newProxy({ BoonA = 4 })
store["LootTypeHistory"] = p1
seen = {}
SaveHooks.SaveWrapper(function()
    seen.hero = CurrentRun.Hero
    seen.workaround = CurrentRun.CoopWorkaroundMainHero
    seen.p1 = p1.raw.BoonA
end)
assert(seen.hero == aliveP1 and seen.workaround == nil, "P2 dead: normal main hero save")
assert(seen.p1 == 4, "P2 dead: player 1 proxy data must be moved")
assert(#locationCalls == 0 and #recordCalls == 0, "P2 dead: no death workaround calls")
assert(coopStub.firstAliveCalls == 0, "P2 dead: first alive hero must not be queried")
assert(next(p1.raw) == nil and p1.moved == 1 and p1.cleaned == 1, "P2 dead: proxy data cleaned")
assertCleanedFields("P2 dead")
assert(#debugCalls == 0, "P2 dead: no failure log")

-- 4. Save function raises (both alive): log, clean proxies, restore fields, keep assert error.
setup(aliveP1, aliveP2)
CurrentRun = { CurrentRoom = room }
p1 = newProxy({ BoonA = 5 })
store["LootTypeHistory"] = p1
local ok, err = pcall(SaveHooks.SaveWrapper, function()
    error("save-boom", 0)
end)
assert(ok == false, "save error: error must propagate")
assert(tostring(err):find("Save progress finished with an error", 1, true), "save error: assert message kept, got " .. tostring(err))
assert(#debugCalls == 1 and debugCalls[1] == "COOP: The game wasn't saved", "save error: failure logged once")
assert(next(p1.raw) == nil and p1.moved == 1 and p1.cleaned == 1, "save error: proxy data cleaned")
assertCleanedFields("save error")

-- 5. Player 1 dead and save function raises: workaround and proxies cleaned, dead hero restored.
setup(deadP1, aliveP2)
CurrentRun = { CurrentRoom = room }
p1 = newProxy({ BoonA = 6 })
store["LootTypeHistory"] = p1
seen = {}
ok, err = pcall(SaveHooks.SaveWrapper, function()
    seen.hero = CurrentRun.Hero
    seen.workaround = CurrentRun.CoopWorkaroundMainHero
    error("save-boom-dead-p1", 0)
end)
assert(ok == false and tostring(err):find("Save progress finished with an error", 1, true), "P1 dead save error: same assert error")
assert(seen.hero == aliveP2 and seen.workaround == deadP1, "P1 dead save error: workaround active during save")
assert(#debugCalls == 1 and debugCalls[1] == "COOP: The game wasn't saved", "P1 dead save error: logged once")
assert(next(p1.raw) == nil and p1.moved == 1 and p1.cleaned == 1, "P1 dead save error: proxy data cleaned")
assert(#locationCalls == 1 and #recordCalls == 1, "P1 dead save error: workaround still recorded while saving")
assertCleanedFields("P1 dead save error")

-- 6. Save function consumes the workaround and raises (DoPatches-like behavior): fields still cleaned.
setup(deadP1, aliveP2)
CurrentRun = { CurrentRoom = room }
p1 = newProxy({ BoonA = 7 })
store["LootTypeHistory"] = p1
ok, err = pcall(SaveHooks.SaveWrapper, function()
    assert(CurrentRun.CoopWorkaroundMainHero == deadP1, "DoPatches case: workaround set before")
    CurrentRun.Hero = deadP1
    CurrentRun.CoopWorkaroundMainHero = nil
    error("after-dopatches", 0)
end)
assert(ok == false and tostring(err):find("Save progress finished with an error", 1, true), "DoPatches case: same assert error")
assert(next(p1.raw) == nil and p1.moved == 1 and p1.cleaned == 1, "DoPatches case: proxy data cleaned")
assertCleanedFields("DoPatches case")
assert(#debugCalls == 1, "DoPatches case: logged once")

-- 7. Proxy move error: every proxy is still cleaned, save is not called, setup error propagates.
setup(aliveP1, aliveP2)
CurrentRun = { CurrentRoom = room }
p1 = newProxy({ BoonA = 8 })
p2 = newProxy({ BoonB = 9 })
p2.moveError = "move-boom"
p1.raw.Stale = true
p2.raw.Stale = true
store["A"] = p1
store["B"] = p2
local baseCalled = false
ok, err = pcall(SaveHooks.SaveWrapper, function()
    baseCalled = true
end)
assert(ok == false and tostring(err):find("move-boom", 1, true), "move error: original error propagates, got " .. tostring(err))
assert(baseCalled == false, "move error: save function must not run")
assert(#debugCalls == 0, "move error: save failure must not be logged")
assert(p2.moved == 1 and p1.moved <= 1, "move error: failing proxy moved once")
for _, proxy in ipairs({ p1, p2 }) do
    assert(next(proxy.raw) == nil, "move error: proxy raw data must be cleaned")
    assert(proxy.cleaned == 1, "move error: every proxy must be cleaned once")
end
assertCleanedFields("move error")

-- 8. Cleanup error on one proxy: other proxies still cleaned, fields restored, error propagates.
setup(aliveP1, aliveP2)
CurrentRun = { CurrentRoom = room }
p1 = newProxy({ BoonA = 10 })
p2 = newProxy({ BoonB = 11 })
p1.cleanError = "clean-boom"
store["A"] = p1
store["B"] = p2
baseCalled = false
ok, err = pcall(SaveHooks.SaveWrapper, function()
    baseCalled = true
end)
assert(ok == false and tostring(err):find("clean-boom", 1, true), "clean error: cleanup error propagates, got " .. tostring(err))
assert(baseCalled == true, "clean error: save function must have run")
assert(p1.cleaned == 1 and p2.cleaned == 1, "clean error: every proxy cleanup attempted")
assert(next(p2.raw) == nil, "clean error: later proxies must still be cleaned")
assertCleanedFields("clean error")
assert(#debugCalls == 0, "clean error: save itself succeeded, no failure log")

-- 9. DoPatches pre-hook restores the dead main hero and clears the workaround.
setup(deadP1, aliveP2)
CurrentRun = { Hero = aliveP2, CoopWorkaroundMainHero = deadP1 }
hookStub.pre.DoPatches()
assert(CurrentRun.Hero == deadP1, "DoPatches pre-hook: dead main hero must be restored")
assert(CurrentRun.CoopWorkaroundMainHero == nil, "DoPatches pre-hook: workaround must be cleared")

-- 10. No main hero or no current run: save runs directly, unchanged.
setup(nil, nil)
CurrentRun = { CurrentRoom = room }
baseCalled = false
SaveHooks.SaveWrapper(function() baseCalled = true end)
assert(baseCalled == true, "no main hero: save function must run directly")
-- no CurrentRun case with stale main hero
setup(aliveP1, aliveP2)
CurrentRun = nil
baseCalled = false
SaveHooks.SaveWrapper(function() baseCalled = true end)
assert(baseCalled == true, "no CurrentRun: save function must run directly")

print("PASS 01_save_wrapper")
