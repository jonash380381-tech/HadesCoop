local H = dofile("tests/helpers.lua")
local MS = H.load("game/scripts/MenuSections.lua")

-- section grouping
local sections = MS.GetSections()
assert(#sections == 2, "two sections")
assert(sections[1].name == "Coop", "first section")
assert(sections[2].name == "Difficulty", "second section")

-- stable order: flat entries
local flat = MS.FlatEntries()
assert(flat[1].type == "heading", "first is heading")
assert(flat[2].type == "entry", "second is entry")

-- every existing entry present
local names = {}
for _, e in ipairs(flat) do if e.type == "entry" then names[e.name] = true end end
for _, n in ipairs({"TextLabels","Player1Outline","Player2Outline","SharedHealth","Keepsake","ReviveTimer","EnemyScaling","EnemyHealth","EnemyDamage","EnemyPreset"}) do
    assert(names[n], "missing entry " .. n)
end

-- paging boundary
local entries = {1,2,3,4,5}
assert(#MS.Page(entries, 2, 0) == 2, "page0")
assert(#MS.Page(entries, 2, 2) == 1, "last page")
assert(MS.TotalPages(entries, 2) == 3, "total pages")

-- bad config-ish: pageSize 0
assert(#MS.Page(entries, 0, 0) == 1, "pageSize 0 clamps to 1")
-- actually pageSize 0 -> 1 per our clamp? check no crash
print("PASS sections")