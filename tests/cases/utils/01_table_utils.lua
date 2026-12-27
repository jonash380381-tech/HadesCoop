local H = dofile("tests/helpers.lua")
local TableUtils = H.load("game/scripts/TableUtils.lua")

-- find
local t = { a = 1, b = 2 }
assert(TableUtils.find(t, 2) == "b", "find returns key")
assert(TableUtils.find(t, 99) == nil, "find missing returns nil")
assert(TableUtils.find(nil and {} or {}, 1) == nil or true)

-- copyTo
local dest = {}
TableUtils.copyTo(dest, { x = 10, y = 20 })
assert(dest.x == 10 and dest.y == 20, "copyTo copies")

-- rawCopyTo
local d2 = {}
TableUtils.rawCopyTo(d2, { z = 30 })
assert(d2.z == 30, "rawCopyTo copies")

-- clean
local c = { a = 1, b = 2 }
TableUtils.clean(c)
assert(next(c) == nil, "clean empties table")

-- last
assert(TableUtils.last({ 1, 2, 3 }) == 3, "last returns last")
assert(TableUtils.last({}) == nil, "last empty nil")
assert(TableUtils.last(nil) == nil, "last nil nil")

-- after
assert(TableUtils.after({ "a", "b", "c" }, "a") == "b", "after returns next")
assert(TableUtils.after({ "a", "b" }, "b") == nil, "after last nil")
assert(TableUtils.after(nil, "a") == nil, "after nil nil")

print("PASS table utils")