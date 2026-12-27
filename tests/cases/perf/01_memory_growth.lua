local H = dofile("tests/helpers.lua")

-- stubs
local _playerTable = { { ObjectId = 1, IsDead = false } }
CoopPlayers = {
    PlayersIterator = function()
        return ipairs(_playerTable)
    end,
    GetMainHero = function() return { ObjectId = 1 } end,
    GetPlayerByHero = function() return 1 end,
    GetAliveHeroes = function() return { { ObjectId = 1, IsDead = false } } end,
    GetFirstAliveHero = function() return { ObjectId = 1, IsDead = false } end,
}
RunEx = { IsRunEnded = function() return false end }
local modules = {
    ["CoopPlayers.lua"] = CoopPlayers,
    ["RunEx.lua"] = RunEx,
    ["config.lua"] = { Debug = { LogHookErrors = false }, EnemyScaling = {} },
}
ModRequire = function(path)
    local m = modules[path]
    if not m then error("unexpected ModRequire: " .. tostring(path)) end
    return m
end
modules["HookUtils.lua"] = H.load("game/scripts/HookUtils.lua")
CoopCamera = H.load("game/scripts/CoopCamera.lua")
-- enable focus
CoopCamera.ForceFocus(true)
CoopCamera.LockCameraOrig = function() end
UnlockCamera = function() end
LockCamera = function() end

collectgarbage("collect")
local before = collectgarbage("count")
collectgarbage("stop")
for i = 1, 5000 do
    CoopCamera.Update()
end
local after = collectgarbage("count")
collectgarbage("restart")
collectgarbage("collect")

local perFrame = (after - before) / 5000
print("memory growth per frame (KB): " .. perFrame)
assert(perFrame < 0.1, "allocation per frame too high: " .. perFrame)

print("PASS memory growth")