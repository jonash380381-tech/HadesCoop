-- Guard: menu and hook scripts must not contain hardcoded English user-facing
-- strings in SetText or DebugPrint calls. Such text belongs in
-- game/scripts/Localization.sjson and is fetched with GetDisplayName.
local files = {
    "game/scripts/CoopMenu.lua",
}
local hookFiles = {
    "game/scripts/hooks/ControlHooks.lua",
    "game/scripts/hooks/DamageHooks.lua",
    "game/scripts/hooks/EnemyAiHooks.lua",
    "game/scripts/hooks/FreezeHooks.lua",
    "game/scripts/hooks/MenuHooks.lua",
    "game/scripts/hooks/ResourceLoadingHooks.lua",
    "game/scripts/hooks/RunHooks.lua",
    "game/scripts/hooks/SaveHooks.lua",
    "game/scripts/hooks/UIHooks.lua",
    "game/scripts/hooks/VulnerabilityHooks.lua",
    "game/scripts/hooks/WeaponHooks.lua",
}
for _, p in ipairs(hookFiles) do files[#files+1] = p end

local allowed = {
    "config.lua", "RoomDuplicated", "Shared", "Keyboard", "Gamepad",
    "ExitNotActive", "MetaProgress", "Boon", "Shop", "Story", "Devotion",
    "HeroExit", "Locked", "COOP:", "CoopMenu_", "CoopPlayers_", "HookUtils_",
    "HeroEx_", "SaveHooks_", "LootRoomDuplicated_", "LootShared_",
}

local function isAllowed(s)
    for _, a in ipairs(allowed) do
        if s:find(a, 1, true) then return true end
    end
    return false
end

for _, path in ipairs(files) do
    local f = assert(io.open(path, "r"))
    local lineNo = 0
    for line in f:lines() do
        lineNo = lineNo + 1
        -- strip comments
        local code = line:gsub("%-%-.*$", "")
        if code:find("SetText") or code:find("DebugPrint") then
            for str in code:gmatch('"([^"]*)"') do
                if str:find(" ") and str:match("[A-Za-z][A-Za-z][A-Za-z][A-Za-z]") then
                    if not isAllowed(str) then
                        f:close()
                        error(path .. ":" .. lineNo .. ": hardcoded user-facing string: " .. str)
                    end
                end
            end
        end
    end
    f:close()
end

print("No hardcoded user-facing strings found")