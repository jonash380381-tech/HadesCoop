-- ControlHooks.AddInputBlock and RemoveInputBlock loop over all players when
-- PlayerIndex is absent, and must not leave PlayerIndex changed on the caller's
-- table, even when the wrapped function raises an error mid-loop.
local H = dofile("tests/helpers.lua")

local wrapped = {}
local playerCount = 2
local modules = {
    ["../CoopPlayers.lua"] = { GetPlayersCount = function() return playerCount end },
    ["../HeroContext.lua"] = { RunWithHeroContext = function(hero, fn, args) fn(args) end },
    ["../HookUtils.lua"] = {
        wrap = function(name, fn) wrapped[name] = fn end,
        onPreFunction = function() end,
        onPostFunction = function() end,
        replace = function() end,
    },
    ["../GameModifed.lua"] = { AdvancedTooltipModifedHandler = function() end },
}
ModRequire = function(path)
    local m = modules[path]
    if not m then error("unexpected ModRequire: " .. tostring(path)) end
    return m
end
OnControlPressed = function() end
H.load("game/scripts/hooks/ControlHooks.lua")

assert(type(wrapped.AddInputBlock) == "function", "AddInputBlock must be wrapped")
assert(type(wrapped.RemoveInputBlock) == "function", "RemoveInputBlock must be wrapped")

for _, hookName in ipairs({ "AddInputBlock", "RemoveInputBlock" }) do
    local hook = wrapped[hookName]

    -- 2 players, no PlayerIndex: calls 1 then 2, table is clean after.
    playerCount = 2
    local calls = {}
    local args = { Name = "Block", Reason = "Cutscene" }
    hook(function(a)
        local snapshot = {}
        for k, v in pairs(a) do snapshot[k] = v end
        calls[#calls + 1] = { arg = a, playerIndex = a.PlayerIndex, snapshot = snapshot }
    end, args)
    assert(#calls == 2, hookName .. ": expected 2 calls")
    assert(calls[1].playerIndex == 1 and calls[2].playerIndex == 2, hookName .. ": players 1 then 2")
    assert(calls[1].arg == args and calls[2].arg == args, hookName .. ": same table passed")
    assert(calls[1].snapshot.Name == "Block" and calls[1].snapshot.Reason == "Cutscene", hookName .. ": other fields kept")
    assert(args.PlayerIndex == nil, hookName .. ": PlayerIndex must be nil after call")
    assert(H.countKeys(args) == 2, hookName .. ": no extra fields left")

    -- Explicit PlayerIndex: one call, value stays.
    calls = {}
    local explicitArgs = { Name = "Block", PlayerIndex = 2 }
    hook(function(a) calls[#calls + 1] = a.PlayerIndex end, explicitArgs)
    assert(#calls == 1 and calls[1] == 2, hookName .. ": explicit player called once")
    assert(explicitArgs.PlayerIndex == 2 and H.countKeys(explicitArgs) == 2, hookName .. ": explicit value unchanged")

    -- 1 player.
    playerCount = 1
    calls = {}
    local oneArgs = { Name = "Block" }
    hook(function(a) calls[#calls + 1] = a.PlayerIndex end, oneArgs)
    assert(#calls == 1 and calls[1] == 1, hookName .. ": one player called once")
    assert(oneArgs.PlayerIndex == nil and H.countKeys(oneArgs) == 1, hookName .. ": one player table clean")

    -- 0 players: no calls, table unchanged.
    playerCount = 0
    calls = {}
    local zeroArgs = { Name = "Block" }
    hook(function(a) calls[#calls + 1] = a.PlayerIndex end, zeroArgs)
    assert(#calls == 0, hookName .. ": no calls for 0 players")
    assert(zeroArgs.PlayerIndex == nil and H.countKeys(zeroArgs) == 1, hookName .. ": 0 players table unchanged")

    -- Empty table stays empty.
    playerCount = 2
    calls = {}
    local emptyArgs = {}
    hook(function(a) calls[#calls + 1] = a.PlayerIndex end, emptyArgs)
    assert(#calls == 2 and next(emptyArgs) == nil, hookName .. ": empty table stays empty")

    -- Error mid-loop on player 2 of 3: error propagates, PlayerIndex removed.
    playerCount = 3
    calls = {}
    local failArgs = { Name = "Block" }
    local ok, err = pcall(hook, function(a)
        calls[#calls + 1] = a.PlayerIndex
        if a.PlayerIndex == 2 then error("mid-loop-fail", 0) end
    end, failArgs)
    assert(ok == false, hookName .. ": mid-loop error must propagate")
    assert(tostring(err):find("mid-loop-fail", 1, true), hookName .. ": message kept, got " .. tostring(err))
    assert(table.concat(calls, ",") == "1,2", hookName .. ": stops at failing player")
    assert(failArgs.PlayerIndex == nil, hookName .. ": PlayerIndex removed after error")
    assert(H.countKeys(failArgs) == 1, hookName .. ": fields restored after error")

    -- Error on first of one player.
    playerCount = 1
    local firstFailArgs = { Name = "Block" }
    ok, err = pcall(hook, function() error("first-fail", 0) end, firstFailArgs)
    assert(ok == false and tostring(err):find("first-fail", 1, true), hookName .. ": first-player error propagates")
    assert(firstFailArgs.PlayerIndex == nil and H.countKeys(firstFailArgs) == 1, hookName .. ": restored after first-player error")

    -- PlayerIndex = false is treated as absent and restored to false.
    playerCount = 2
    calls = {}
    local falseArgs = { Name = "Block", PlayerIndex = false }
    hook(function(a) calls[#calls + 1] = a.PlayerIndex end, falseArgs)
    assert(#calls == 2 and calls[1] == 1 and calls[2] == 2, hookName .. ": false treated as no player")
    assert(falseArgs.PlayerIndex == false, hookName .. ": false restored after call")

    local falseFailArgs = { Name = "Block", PlayerIndex = false }
    calls = {}
    ok, err = pcall(hook, function(a)
        calls[#calls + 1] = a.PlayerIndex
        error("false-fail", 0)
    end, falseFailArgs)
    assert(ok == false and tostring(err):find("false-fail", 1, true), hookName .. ": false error propagates")
    assert(#calls == 1 and calls[1] == 1, hookName .. ": called once before error")
    assert(falseFailArgs.PlayerIndex == false, hookName .. ": false restored after error")

    -- Explicit PlayerIndex with error: caller value unchanged.
    playerCount = 2
    local explicitFailArgs = { Name = "Block", PlayerIndex = 2 }
    ok, err = pcall(hook, function() error("explicit-fail", 0) end, explicitFailArgs)
    assert(ok == false and tostring(err):find("explicit-fail", 1, true), hookName .. ": explicit error propagates")
    assert(explicitFailArgs.PlayerIndex == 2 and H.countKeys(explicitFailArgs) == 2, hookName .. ": explicit value unchanged")
end

-- Sequential calls on the same table.
playerCount = 2
local sequence = {}
local sharedArgs = { Name = "Block" }
wrapped.AddInputBlock(function(a) sequence[#sequence + 1] = "add" .. tostring(a.PlayerIndex) end, sharedArgs)
wrapped.RemoveInputBlock(function(a) sequence[#sequence + 1] = "remove" .. tostring(a.PlayerIndex) end, sharedArgs)
assert(table.concat(sequence, ",") == "add1,add2,remove1,remove2", "sequence: order " .. table.concat(sequence, ","))
assert(sharedArgs.PlayerIndex == nil and next(sharedArgs) == "Name", "sequence: shared args clean")

print("PASS 06_input_block_player_index")
