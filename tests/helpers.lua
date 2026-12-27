-- Shared helpers for standalone Lua test cases.
-- Cases run with the repository root as the working directory.
local Helpers = {}

local source = debug.getinfo(1, "S").source
local root = source:match("^@(.*)/tests/helpers%.lua$") or "."
Helpers.root = root

function Helpers.path(relative)
    return root .. "/" .. relative
end

function Helpers.load(relative)
    local file = Helpers.path(relative)
    local chunk, err = loadfile(file)
    if not chunk then
        error("cannot load " .. file .. ": " .. tostring(err))
    end
    return chunk()
end

function Helpers.assertLoads(relative)
    local file = Helpers.path(relative)
    local chunk, err = loadfile(file)
    if not chunk then
        error("syntax error in " .. file .. ": " .. tostring(err))
    end
end

function Helpers.countKeys(t)
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    return n
end

return Helpers
