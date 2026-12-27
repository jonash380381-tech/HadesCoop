-- tools/lua_globals_check.lua
-- Usage: lua tools/lua_globals_check.lua <root>
-- Reports global reads/writes not in the whitelist.

local root = arg[1] or "."

-- Build whitelist of known globals: Lua builtins + game API + project globals.
local whitelist = {}
local function allow(name) whitelist[name] = true end

-- Lua 5.2 builtins and standard modules
for _, n in ipairs({"_G","_VERSION","arg","assert","collectgarbage","coroutine","debug",
  "dofile","error","getmetatable","io","ipairs","load","loadfile","loadstring","math",
  "next","os","package","pairs","pcall","print","rawequal","rawget","rawlen","rawset",
  "require","select","setmetatable","string","table","tonumber","tostring","type",
  "unpack","xpcall"}) do allow(n) end

-- game API globals observed in the codebase (extend as needed)
for _, n in ipairs({"Hero","CurrentRun","CurrentRoom","Config","DebugPrint","GetDisplayName",
  "ModRequire","CoopPlayers","HeroContext","HeroEx","RunEx","CoopCamera","GameFlags",
  "CoopControl","HeroContextProxyStore","TableUtils","LootQuery","OfferedExitDoors",
  "TraitData","GameState","WeaponSets","CreateTextBox","AddOutline","SetUntargetable",
  "SetUnitProperty","MergeTables","CreateRoom","ChooseNextRoomData","AssignRoomToExitDoor",
  "SetupRoomReward","CreateDoorRewardPreview","ExitDoorUnlockedPresentation",
  "FullScreenFadeOutAnimation","FullScreenFadeInAnimation","GetClosest","GetIdsByType",
  "Move","RecordObjectState","SetPlayerInvulnerable","SetPlayerVulnerable",
  "AddInputBlock","RemoveInputBlock","wait","thread","ScreenData","Game","HookTable",
  "ModUtil","Language","Localization","DestroyTextBox","CreateLoot","CreateConsumableItem",
  "LeaveRoom","CheckSpecialDoorRequirement","IsGameStateEligible","ForbiddenShopItemTaken",
  "FullScreenFadeOutAnimation","RandomInt","HeroData","WeaponSets","TraitData",
  "GetLocation","CoopGetPlayersCount","CoopHasPlayer","CoopCreatePlayer",
  "CoopCreatePlayerUnit","CoopControl","CoopCamera",
  "GetTempRuntimeData","OnKeyPressed","OnAnyLoad","OnMenuOpened",
  "OnPreThingCreation","MainMenuAPIAddGamemode","OnPostUpdate","OnUpdate",
  "OnLoad","OnSave"}) do allow(n) end

-- Pre-scan: collect global names assigned at top level (Name = ...) and function defs
local function scanGlobals()
    local handle = io.popen("find '" .. root .. "/game/scripts' -type f -name '*.lua'")
    if not handle then return end
    for line in handle:lines() do
        local f = io.open(line, "r")
        if f then
            local src = f:read("*a")
            f:close()
            for name in src:gmatch("\n([A-Za-z_][A-Za-z0-9_]*)%s*=") do allow(name) end
            for name in src:gmatch("function%s+([A-Za-z_][A-Za-z0-9_]*)%s*%(") do allow(name) end
        end
    end
    handle:close()
end
scanGlobals()

-- Proxy for unknown globals that records accesses.
local function makeProxy(name, accessed, written, env)
    local p = {}
    local mt = {
        __index = function(_, k) return makeProxy(name, accessed, written, env) end,
        __newindex = function(_, k, v) end,
        __call = function(...) return makeProxy(name, accessed, written, env) end,
    }
    setmetatable(p, mt)
    return p
end

local function checkFile(path)
    local f = io.open(path, "r")
    if not f then return {} end
    local src = f:read("*a")
    f:close()

    local accessed = {}
    local written = {}
    local env = {}
    setmetatable(env, {
        __index = function(_, k)
            accessed[k] = true
            if whitelist[k] then
                -- return a real-ish proxy so chained use works
                return makeProxy(k, accessed, written, env)
            end
            return makeProxy(k, accessed, written, env)
        end,
        __newindex = function(_, k, v)
            written[k] = true
            rawset(env, k, v)
        end,
    })
    -- provide ModRequire
    env.ModRequire = function(p)
        return makeProxy("ModRequire:" .. tostring(p), accessed, written, env)
    end

    local fn, err = load(src, path, "t", env)
    if not fn then
        io.write("SYNTAX FAIL: " .. path .. "\n")
        io.write("    " .. tostring(err) .. "\n")
        return { "__syntax__" }
    end
    local ok, runerr = pcall(fn)
    if not ok then
        -- execution error; report but continue
        io.write("RUNTIME FAIL: " .. path .. "\n")
        io.write("    " .. tostring(runerr) .. "\n")
    end

    local unknowns = {}
    for k in pairs(accessed) do
        -- top-level global name is before first dot
        local top = k:match("^[^.]+")
        if not whitelist[top] then
            unknowns[top] = true
        end
    end
    for k in pairs(written) do
        local top = k:match("^[^.]+")
        if not whitelist[top] then
            unknowns[top] = true
        end
    end
    return unknowns
end

-- Collect files
local handle = io.popen("find '" .. root .. "/game/scripts' -type f -name '*.lua'")
local files = {}
if handle then
    for line in handle:lines() do table.insert(files, line) end
    handle:close()
end

local anyFail = false
for _, path in ipairs(files) do
    local rel = path:sub(#root + 2)
    local unknowns = checkFile(path)
    local names = {}
    for k in pairs(unknowns) do table.insert(names, k) end
    table.sort(names)
    if #names > 0 then
        anyFail = true
        io.write("UNKNOWN GLOBALS in " .. rel .. ":\n")
        for _, n in ipairs(names) do
            io.write("    " .. n .. "\n")
        end
    end
end

if anyFail then
    os.exit(1)
end
io.write("Global check: OK\n")
