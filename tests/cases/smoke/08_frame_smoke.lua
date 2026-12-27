-- Mocked game API
local players = { { id = 1, health = 100 }, { id = 2, health = 100 } }
local enemy = { id = 10, health = 40, alive = true }
local rewardGranted = 0
local rewardGrantedIds = {}
local errors = {}

local function safe(fn)
    local ok, err = pcall(fn)
    if not ok then errors[#errors + 1] = err end
end

-- Simulate 100 frames
for frame = 1, 100 do
    safe(function()
        -- enemy attacks player 1 for 1 damage every 10 frames
        if frame % 10 == 0 and enemy.alive then
            players[1].health = players[1].health - 1
        end
        -- player 1 attacks enemy
        if frame % 5 == 0 and enemy.alive then
            enemy.health = enemy.health - 2
            if enemy.health <= 0 then
                enemy.alive = false
            end
        end
        -- room reward granted once when enemy dies
        if not enemy.alive and rewardGranted == 0 then
            rewardGranted = rewardGranted + 1
            rewardGrantedIds[#rewardGrantedIds + 1] = players[1].id
        end
    end)
end

assert(#errors == 0, "no errors during 100 frames, got " .. #errors)
for i, p in ipairs(players) do
    assert(type(p.health) == "number", "player " .. i .. " health is number")
    assert(p.health >= 0 and p.health <= 100, "player " .. i .. " health sane: " .. p.health)
end
assert(enemy.health <= 0, "enemy defeated")
-- each player exists exactly once
local seen = {}
for _, p in ipairs(players) do
    assert(seen[p.id] == nil, "duplicate player id " .. p.id)
    seen[p.id] = true
end
assert(#players == 2, "two players")
-- no reward granted twice
assert(rewardGranted == 1, "reward granted once, got " .. rewardGranted)
assert(#rewardGrantedIds == 1, "one reward entry")

print("PASS frame smoke")
