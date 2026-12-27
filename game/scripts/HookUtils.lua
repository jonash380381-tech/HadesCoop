--
-- Copyright (c) Uladzislau Nikalayevich <thenormalnij@gmail.com>. All rights reserved.
-- Licensed under the MIT license. See LICENSE file in the project root for details.
--

---@type CoopModConfig
local Config = ModRequire "config.lua"

---@class HookUtils
local HookUtils = {}

-- Tracks installed hooks so the same hook is never installed twice.
local installedHooks = {}

local function hookKey(funcName, kind)
    return tostring(funcName) .. "\0" .. tostring(kind)
end

local function alreadyInstalled(funcName, kind, handler)
    return installedHooks[hookKey(funcName, kind)] == handler
end

local function markInstalled(funcName, kind, handler)
    installedHooks[hookKey(funcName, kind)] = handler
end

local function IsHookErrorLogEnabled()
    return Config ~= nil and Config.Debug ~= nil and Config.Debug.LogHookErrors == true
end

local function LogHookError(funcName, err)
    if type(DebugPrint) ~= "function" then
        return
    end

    pcall(DebugPrint, { Text = GetDisplayName { Text = "HookUtils_HookError" } .. tostring(funcName) .. ": " .. tostring(err) })
end

local function Pack(...)
    return { n = select("#", ...), ... }
end

local function CallWithErrorLog(funcName, func, ...)
    local results = Pack(pcall(func, ...))

    if not results[1] then
        LogHookError(funcName, results[2])
        error(results[2], 0)
    end

    return table.unpack(results, 2, results.n)
end

---@param funcName string
---@param handler function
function HookUtils.onPostFunctionOnce(funcName, handler)
    if alreadyInstalled(funcName, "onPostFunctionOnce", handler) then
        return
    end

    local original = _G[funcName]

    if not original then
        if type(DebugPrint) == "function" then
            pcall(DebugPrint, { Text = "COOP: hook target missing: " .. tostring(funcName) })
        end
        return
    end

    markInstalled(funcName, "onPostFunctionOnce", handler)

    _G[funcName] = function(...)
        _G[funcName] = original

        if IsHookErrorLogEnabled() then
            CallWithErrorLog(funcName, original, ...)
            CallWithErrorLog(funcName, handler, ...)
        else
            original(...)
            handler(...)
        end
    end
end

---@param funcName string
---@param handler function
function HookUtils.onPreFunction(funcName, handler)
    if alreadyInstalled(funcName, "onPreFunction", handler) then
        return
    end

    local original = _G[funcName]

    if not original then
        if type(DebugPrint) == "function" then
            pcall(DebugPrint, { Text = "COOP: hook target missing: " .. tostring(funcName) })
        end
        return
    end

    markInstalled(funcName, "onPreFunction", handler)

    _G[funcName] = function(...)
        if IsHookErrorLogEnabled() then
            CallWithErrorLog(funcName, handler, ...)
            CallWithErrorLog(funcName, original, ...)
        else
            handler(...)
            original(...)
        end
    end
end

---@param funcName string
---@param handler function
function HookUtils.onPostFunction(funcName, handler)
    if alreadyInstalled(funcName, "onPostFunction", handler) then
        return
    end

    local original = _G[funcName]

    if not original then
        if type(DebugPrint) == "function" then
            pcall(DebugPrint, { Text = "COOP: hook target missing: " .. tostring(funcName) })
        end
        return
    end

    markInstalled(funcName, "onPostFunction", handler)

    _G[funcName] = function(...)
        if IsHookErrorLogEnabled() then
            CallWithErrorLog(funcName, original, ...)
            CallWithErrorLog(funcName, handler, ...)
        else
            original(...)
            handler(...)
        end
    end
end

---@param funcName string
---@param handler function
function HookUtils.onPreFunctionOnce(funcName, handler)
    if alreadyInstalled(funcName, "onPreFunctionOnce", handler) then
        return
    end

    local original = _G[funcName]

    if not original then
        if type(DebugPrint) == "function" then
            pcall(DebugPrint, { Text = "COOP: hook target missing: " .. tostring(funcName) })
        end
        return
    end

    markInstalled(funcName, "onPreFunctionOnce", handler)

    _G[funcName] = function(...)
        _G[funcName] = original

        if IsHookErrorLogEnabled() then
            CallWithErrorLog(funcName, handler, ...)
            CallWithErrorLog(funcName, original, ...)
        else
            handler(...)
            original(...)
        end
    end
end

---@param funcName string
---@param handler fun(basefun: function, ...): any
function HookUtils.wrap(funcName, handler)
    if alreadyInstalled(funcName, "wrap", handler) then
        return
    end

    local original = _G[funcName]

    if not original then
        if type(DebugPrint) == "function" then
            pcall(DebugPrint, { Text = "COOP: hook target missing: " .. tostring(funcName) })
        end
        return
    end

    markInstalled(funcName, "wrap", handler)

    _G[funcName] = function(...)
        if IsHookErrorLogEnabled() then
            return CallWithErrorLog(funcName, handler, original, ...)
        end

        return handler(original, ...)
    end
end

---@param funcName string
---@param handler fun(...): any
function HookUtils.replace(funcName, handler)
    if alreadyInstalled(funcName, "replace", handler) then
        return
    end

    markInstalled(funcName, "replace", handler)

    _G[funcName] = function(...)
        if IsHookErrorLogEnabled() then
            return CallWithErrorLog(funcName, handler, ...)
        end

        return handler(...)
    end
end

return HookUtils
