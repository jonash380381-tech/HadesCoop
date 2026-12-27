-- HookUtils: optional Lua hook error log (Config.Debug.LogHookErrors).
-- Off: same results and errors, no DebugPrint calls.
-- On: hook errors are logged with the hook name and message, then raised again.
local H = dofile("tests/helpers.lua")

local Config = H.load("game/scripts/config.lua")
assert(Config.Debug and Config.Debug.LogHookErrors == false, "LogHookErrors must default to false")

local debugMessages = {}
DebugPrint = function(args)
    debugMessages[#debugMessages + 1] = args and args.Text
end
GetDisplayName = function(args)
    if args and args.Text == "HookUtils_HookError" then
        return "COOP: Lua hook error in "
    end
    return args and tostring(args.Text) or ""
end

ModRequire = function(path)
    assert(path == "config.lua", "unexpected ModRequire: " .. tostring(path))
    return Config
end

local HookUtils = H.load("game/scripts/HookUtils.lua")

local function resetLog()
    debugMessages = {}
end

local function countLogsWith(text)
    local n = 0
    for _, msg in ipairs(debugMessages) do
        if tostring(msg):find(text, 1, true) then
            n = n + 1
        end
    end
    return n
end

-- ===== Option OFF: behavior must match the old implementation =====
assert(Config.Debug.LogHookErrors == false)

-- wrap: multiple return values, including nil in the middle, are kept.
TestWrap = function(a, b, c)
    return a + b, nil, c
end
HookUtils.wrap("TestWrap", function(base, ...)
    local x, y, z = base(...)
    return x * 2, y, z, "extra"
end)
resetLog()
local r1, r2, r3, r4 = TestWrap(2, 3, "z")
assert(r1 == 10 and r2 == nil and r3 == "z" and r4 == "extra", "off: wrap return values")
assert(select("#", TestWrap(1, 2, 3)) == 4, "off: wrap keeps 4 return slots")
assert(#debugMessages == 0, "off: no debug log calls")

-- wrap: error message is not changed and nothing is logged.
TestWrapErr = function()
    error("raw-wrap-error", 0)
end
HookUtils.wrap("TestWrapErr", function(base, ...)
    return base(...)
end)
resetLog()
local ok, err = pcall(TestWrapErr)
assert(ok == false and err == "raw-wrap-error", "off: wrap error unchanged, got " .. tostring(err))
assert(#debugMessages == 0, "off: wrap error must not log")

-- onPreFunction: handler then original, return values discarded (same as before).
local order = {}
PreFn = function(x)
    order[#order + 1] = "orig:" .. x
    return "ignored"
end
HookUtils.onPreFunction("PreFn", function(x)
    order[#order + 1] = "pre:" .. x
end)
resetLog()
local preRet = PreFn("a")
assert(preRet == nil, "off: onPreFunction return value must stay nil")
assert(table.concat(order, ",") == "pre:a,orig:a", "off: onPreFunction order")
assert(#debugMessages == 0, "off: onPreFunction no log")

-- onPostFunction: original then handler.
local orderPost = {}
PostFn = function(x)
    orderPost[#orderPost + 1] = "orig:" .. x
end
HookUtils.onPostFunction("PostFn", function(x)
    orderPost[#orderPost + 1] = "post:" .. x
end)
resetLog()
assert(PostFn("b") == nil, "off: onPostFunction return value must stay nil")
assert(table.concat(orderPost, ",") == "orig:b,post:b", "off: onPostFunction order")
assert(#debugMessages == 0, "off: onPostFunction no log")

-- replace: return values and errors pass through.
HookUtils.replace("ReplacedFn", function(a, b)
    return a + b, a - b
end)
resetLog()
local s1, s2 = ReplacedFn(9, 4)
assert(s1 == 13 and s2 == 5, "off: replace return values")
assert(#debugMessages == 0, "off: replace no log")

-- onPreFunctionOnce: hook restores itself before handler runs.
local preOnceOrder = {}
PreOnceFn = function()
    preOnceOrder[#preOnceOrder + 1] = "orig"
end
HookUtils.onPreFunctionOnce("PreOnceFn", function()
    preOnceOrder[#preOnceOrder + 1] = "once"
end)
PreOnceFn()
PreOnceFn()
assert(table.concat(preOnceOrder, ",") == "once,orig,orig", "off: onPreFunctionOnce must run once")

-- onPostFunctionOnce: hook restores itself before original runs.
local postOnceOrder = {}
PostOnceFn = function()
    postOnceOrder[#postOnceOrder + 1] = "orig"
end
HookUtils.onPostFunctionOnce("PostOnceFn", function()
    postOnceOrder[#postOnceOrder + 1] = "once"
end)
PostOnceFn()
PostOnceFn()
assert(table.concat(postOnceOrder, ",") == "orig,once,orig", "off: onPostFunctionOnce must run once")

-- ===== Option ON: errors are logged with hook name and message, then raised =====
Config.Debug.LogHookErrors = true

-- wrap: handler error logs and raises.
TestLogWrap = function(a, b)
    return a + b
end
HookUtils.wrap("TestLogWrap", function(base, ...)
    return base(...) * 10
end)
resetLog()
local sumVal = TestLogWrap(2, 3)
assert(sumVal == 50, "on: wrap normal call")
local rA, rB = TestLogWrap(3, 4)
assert(rA == 70, "on: wrap normal return")
assert(#debugMessages == 0, "on: normal calls do not log")

TestLogWrap = function()
    error("handler-boom", 0)
end
HookUtils.wrap("TestLogWrap", function(base, ...)
    return base(...)
end)
resetLog()
ok, err = pcall(TestLogWrap)
assert(ok == false and err == "handler-boom", "on: hook error must still be raised, got " .. tostring(err))
assert(#debugMessages == 1, "on: exactly one log entry, got " .. #debugMessages)
assert(countLogsWith("TestLogWrap") == 1, "on: log must name the hook")
assert(countLogsWith("handler-boom") == 1, "on: log must include the error message")

-- wrap: base function error logs and raises.
TestLogBase = function()
    error("base-boom", 0)
end
HookUtils.wrap("TestLogBase", function(base, ...)
    return base(...)
end)
resetLog()
ok, err = pcall(TestLogBase)
assert(ok == false and err == "base-boom", "on: base error must still be raised")
assert(#debugMessages == 1 and countLogsWith("TestLogBase") == 1 and countLogsWith("base-boom") == 1, "on: base error log")

-- wrap: multiple return values including nil slots are preserved when logging is on.
TestMulti = function()
    return 1, nil, 3, nil
end
HookUtils.wrap("TestMulti", function(base, ...)
    return base(...)
end)
assert(select("#", TestMulti()) == 4, "on: return count preserved")
local m1, m2, m3, m4 = TestMulti()
assert(m1 == 1 and m2 == nil and m3 == 3 and m4 == nil, "on: return values preserved")

-- onPreFunction: handler error is logged and original does not run.
local preRan = 0
LogPre = function()
    preRan = preRan + 1
end
HookUtils.onPreFunction("LogPre", function()
    error("pre-handler-boom", 0)
end)
resetLog()
ok, err = pcall(LogPre)
assert(ok == false and err == "pre-handler-boom", "on: pre handler error raised")
assert(preRan == 0, "on: original must not run after pre handler error")
assert(#debugMessages == 1 and countLogsWith("LogPre") == 1 and countLogsWith("pre-handler-boom") == 1, "on: pre handler error log")

-- onPreFunction: original error is logged after the handler ran.
LogPre2 = function()
    error("pre-orig-boom", 0)
end
local pre2HandlerRan = 0
HookUtils.onPreFunction("LogPre2", function()
    pre2HandlerRan = pre2HandlerRan + 1
end)
resetLog()
ok, err = pcall(LogPre2)
assert(ok == false and err == "pre-orig-boom" and pre2HandlerRan == 1, "on: pre original error raised")
assert(#debugMessages == 1 and countLogsWith("LogPre2") == 1 and countLogsWith("pre-orig-boom") == 1, "on: pre original error log")

-- onPostFunction: original error is logged and post handler does not run.
local postRan = 0
LogPost = function()
    error("post-orig-boom", 0)
end
HookUtils.onPostFunction("LogPost", function()
    postRan = postRan + 1
end)
resetLog()
ok, err = pcall(LogPost)
assert(ok == false and err == "post-orig-boom" and postRan == 0, "on: post original error raised, handler skipped")
assert(#debugMessages == 1 and countLogsWith("LogPost") == 1 and countLogsWith("post-orig-boom") == 1, "on: post original error log")

-- onPostFunction: handler error is logged after original ran.
local postOrigRan = 0
LogPost2 = function()
    postOrigRan = postOrigRan + 1
end
HookUtils.onPostFunction("LogPost2", function()
    error("post-handler-boom", 0)
end)
resetLog()
ok, err = pcall(LogPost2)
assert(ok == false and err == "post-handler-boom" and postOrigRan == 1, "on: post handler error raised")
assert(#debugMessages == 1 and countLogsWith("LogPost2") == 1 and countLogsWith("post-handler-boom") == 1, "on: post handler error log")

-- onPreFunctionOnce: hook is restored before the error, and the error is logged.
local preOnceOn = 0
LogPreOnce = function()
    preOnceOn = preOnceOn + 1
end
HookUtils.onPreFunctionOnce("LogPreOnce", function()
    error("pre-once-boom", 0)
end)
resetLog()
ok, err = pcall(LogPreOnce)
assert(ok == false and err == "pre-once-boom", "on: pre once error raised")
assert(#debugMessages == 1 and countLogsWith("LogPreOnce") == 1 and countLogsWith("pre-once-boom") == 1, "on: pre once error log")
resetLog()
LogPreOnce()
assert(preOnceOn == 1, "on: pre once hook removed after error")
assert(#debugMessages == 0, "on: pre once restored call does not log")

-- onPostFunctionOnce: hook is restored before the error, and the error is logged.
local postOnceOn = 0
LogPostOnce = function()
    postOnceOn = postOnceOn + 1
end
HookUtils.onPostFunctionOnce("LogPostOnce", function()
    error("post-once-boom", 0)
end)
resetLog()
ok, err = pcall(LogPostOnce)
assert(ok == false and err == "post-once-boom" and postOnceOn == 1, "on: post once error raised")
assert(#debugMessages == 1 and countLogsWith("LogPostOnce") == 1 and countLogsWith("post-once-boom") == 1, "on: post once error log")
resetLog()
LogPostOnce()
assert(postOnceOn == 2, "on: post once hook removed after error")
assert(#debugMessages == 0, "on: post once restored call does not log")

-- replace: return values kept, errors logged and raised.
HookUtils.replace("LogReplace", function(a)
    return a * 2, a * 3
end)
resetLog()
local q1, q2 = LogReplace(5)
assert(q1 == 10 and q2 == 15 and #debugMessages == 0, "on: replace normal call")
LogReplace = function()
    error("replace-boom", 0)
end
HookUtils.replace("LogReplace", function()
    error("replace-boom", 0)
end)
resetLog()
ok, err = pcall(LogReplace)
assert(ok == false and err == "replace-boom", "on: replace error raised")
assert(#debugMessages == 1 and countLogsWith("LogReplace") == 1 and countLogsWith("replace-boom") == 1, "on: replace error log")

-- Non-string error objects are logged and raised unchanged.
local errObject = { Code = 42 }
TestErrObj = function()
    error(errObject, 0)
end
HookUtils.wrap("TestErrObj", function(base, ...)
    return base(...)
end)
resetLog()
ok, err = pcall(TestErrObj)
assert(ok == false and err == errObject, "on: error object identity preserved")
assert(#debugMessages == 1 and countLogsWith("TestErrObj") == 1, "on: error object log hook name")

-- A broken DebugPrint must not replace the original error.
TestLogBroken = function()
    error("real-error", 0)
end
HookUtils.wrap("TestLogBroken", function(base, ...)
    return base(...)
end)
local savedDebugPrint = DebugPrint
DebugPrint = function()
    error("debug-print-broken", 0)
end
ok, err = pcall(TestLogBroken)
DebugPrint = savedDebugPrint
assert(ok == false and err == "real-error", "on: original error survives a broken DebugPrint, got " .. tostring(err))

-- Missing DebugPrint must not replace the original error either.
debugMessages = {}
DebugPrint = nil
ok, err = pcall(TestLogBroken)
DebugPrint = savedDebugPrint
assert(ok == false and err == "real-error", "on: original error survives missing DebugPrint, got " .. tostring(err))

-- Yielding inside a wrapped function still works with logging on.
TestYield = function(v)
    coroutine.yield("paused")
    return v * 3
end
HookUtils.wrap("TestYield", function(base, v)
    return base(v) + 1
end)
resetLog()
local co = coroutine.create(function()
    return TestYield(4)
end)
local yieldOk, yieldValue = coroutine.resume(co)
assert(yieldOk == true and yieldValue == "paused", "on: wrapped function can yield")
local finishOk, finishValue = coroutine.resume(co)
assert(finishOk == true and finishValue == 13, "on: wrapped function result after yield, got " .. tostring(finishValue))

-- Turning logging back off stops logging again.
Config.Debug.LogHookErrors = false
resetLog()
ok, err = pcall(TestLogWrap)
assert(ok == false and err == "handler-boom" and #debugMessages == 0, "off again: no logs")

print("HookUtils error log: all cases passed")
