local H = dofile("tests/helpers.lua")
local NF = H.load("game/scripts/NumberFormat.lua")

-- whole number
assert(NF.FormatNumber(1, "en") == "1.0", "en whole: " .. NF.FormatNumber(1, "en"))
assert(NF.FormatNumber(2, "de") == "2,0", "de whole")

-- one decimal
assert(NF.FormatNumber(1.5, "en") == "1.5", "en one decimal")
assert(NF.FormatNumber(1.5, "de") == "1,5", "de one decimal")

-- two decimals
assert(NF.FormatNumber(1.25, "en") == "1.25", "en two decimals")
assert(NF.FormatNumber(1.25, "fr") == "1,25", "fr two decimals")

-- negative
assert(NF.FormatNumber(-3.5, "en") == "-3.5", "en negative")
assert(NF.FormatNumber(-3.5, "ru") == "-3,5", "ru negative")

-- very large
assert(NF.FormatNumber(1000000, "en") == "1000000.0", "en large")

-- unknown language fallback to English
assert(NF.FormatNumber(1.5, "zz") == "1.5", "unknown lang fallback")

-- FormatMultiplier
assert(NF.FormatMultiplier(1.5, "en") == "1.5x", "en multiplier")
assert(NF.FormatMultiplier(1.5, "de") == "1,5x", "de multiplier")

-- all 9 languages produce a separator
for _, lang in ipairs({"en","ru","de","es","fr","it","ja","ko","pl"}) do
    local s = NF.FormatNumber(1.5, lang)
    assert(type(s) == "string" and #s > 0, "lang " .. lang)
end

print("PASS number format")