local function read(path)
    local f = io.open(path, "r")
    if not f then return "" end
    local s = f:read("*a")
    f:close()
    return s
end

local menu = read("game/scripts/CoopMenu.lua")

local modules = {
    { name = "ScalingPresets", toggle = "EnemyPreset" },
    { name = "ReviveTimer", toggle = "ReviveTimer" },
    { name = "SharedHealthPool", toggle = "SharedHealth" },
    { name = "KeepsakeSelection", toggle = "Keepsake" },
}

for _, m in ipairs(modules) do
    local required = menu:find('ModRequire "' .. m.name .. '.lua"') ~= nil
    assert(required, m.name .. " not required in CoopMenu")
    local toggled = menu:find(m.toggle) ~= nil
    assert(toggled, m.name .. " toggle missing in CoopMenu")
end

-- EnemyScaling must be used in hooks
local ai = read("game/scripts/hooks/EnemyAiHooks.lua")
local dmg = read("game/scripts/hooks/DamageHooks.lua")
assert(ai:find("ScalingUtils") ~= nil, "ScalingUtils missing in EnemyAiHooks")
assert(dmg:find("ScalingUtils") ~= nil or dmg:find("EnemyScaling") ~= nil, "scaling missing in DamageHooks")

print("Wiring audit: OK")