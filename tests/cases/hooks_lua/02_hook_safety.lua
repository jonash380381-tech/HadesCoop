local H = dofile("tests/helpers.lua")

GetDisplayName = function(args)
    if args and args.Text == "HookUtils_HookError" then
        return "COOP: Lua hook error in "
    end
    return args and tostring(args.Text) or ""
end

local function freshConfig()
    local c = H.load("game/scripts/config.lua")
    c.Debug = c.Debug or {}
    c.Debug.LogHookErrors = true
    return c
end

local Config = freshConfig()
ModRequire = function(path)
    if path == "config.lua" then return Config end
    error("unexpected ModRequire: " .. tostring(path))
end

local HookUtils = H.load("game/scripts/HookUtils.lua")

-- 1. Double install: body must not run twice.
local calls = 0
DoubleFn = function(x)
    calls = calls + 1
    return x + 1
end
local doubleHandler = function(base, x)
    return base(x) * 10
end
HookUtils.wrap("DoubleFn", doubleHandler)
local r1 = DoubleFn(2)
assert(r1 == 30, "first install result, got " .. tostring(r1))
-- install again with the same handler: must be ignored
HookUtils.wrap("DoubleFn", doubleHandler)
local r2 = DoubleFn(2)
assert(r2 == 30, "double install must not compound, got " .. tostring(r2))
assert(calls == 2, "original called once per invocation, got " .. tostring(calls))

-- 2. Hook errors: throwing body is caught, logged once, rest keeps working.
local debugMessages = {}
DebugPrint = function(args) debugMessages[#debugMessages + 1] = args and args.Text end

ThrowFn = function() return 1 end
HookUtils.wrap("ThrowFn", function(base)
    error("boom-hook", 0)
end)
local ok, err = pcall(ThrowFn)
assert(ok == false and tostring(err):find("boom-hook", 1, true), "throwing hook must raise")
assert(#debugMessages == 1, "logged once, got " .. #debugMessages)

-- another hook on a different function still works
OtherFn = function(x) return x + 5 end
HookUtils.wrap("OtherFn", function(base, x) return base(x) * 2 end)
assert(OtherFn(3) == 16, "other hook works after throw")

-- 3. Missing target: skipped with a log line, no error.
local missingLogs = {}
DebugPrint = function(args) missingLogs[#missingLogs + 1] = args and args.Text end
local pcallOk = pcall(function()
    HookUtils.wrap("DoesNotExistFn", function(base) return base() end)
end)
assert(pcallOk == true, "missing target must not error")
assert(#missingLogs == 1, "missing target logged once, got " .. #missingLogs)
assert(tostring(missingLogs[1]):find("DoesNotExistFn", 1, true), "log names the target")

-- onPreFunction missing target also skips with log
local preLogs = {}
DebugPrint = function(args) preLogs[#preLogs + 1] = args and args.Text end
HookUtils.onPreFunction("AlsoMissing", function() end)
assert(#preLogs == 1, "onPreFunction missing target logged")

print("PASS hook safety")