local f = assert(io.open("game/scripts/Localization.sjson", "r"))
local src = f:read("*a")
f:close()

local function utf8len(s)
    local n = 0
    for i = 1, #s do
        if (string.byte(s, i) >= 0xC0) or (string.byte(s, i) < 0x80) then
            -- count lead bytes and ascii
        end
    end
    n = 0
    for i = 1, #s do
        if bit32.band(string.byte(s, i), 0xC0) ~= 0x80 then
            n = n + 1
        end
    end
    return n
end

local currentLang = nil
local entries = {}
local currentId = nil
for line in src:gmatch("[^\n]*") do
    local lang = line:match('lang%s*=%s*"([A-Za-z]+)"')
    if lang then currentLang = lang end
    local id = line:match('Id%s*=%s*"([^"]+)"')
    if id then currentId = id end
    local dn = line:match('DisplayName%s*=%s*"([^"]*)"')
    local labelKeys = { TextLabels=true, Player1Outline=true, Player2Outline=true, EnemyScaling=true, EnemyHealth=true, EnemyDamage=true, Back=true, Settings=true, On=true, Off=true, SectionCoop=true, SectionDifficulty=true, EnemyPreset=true, ReviveTimer=true, SharedHealth=true, Keepsake=true, LabelsAbovePlayers=true, P1Outline=true, P2Outline=true }
    if dn and currentId and currentLang and currentId:match("^CoopMenu_") and labelKeys[currentId:gsub("^CoopMenu_", "")] then
        entries[currentId] = entries[currentId] or {}
        entries[currentId][currentLang] = dn
    end
end

local langs = {"en","ru","de","es","fr","it","ja","ko","pl"}
local limit = 40
for _, lang in ipairs(langs) do
    local longest, longestId = 0, nil
    for id, ls in pairs(entries) do
        local t = ls[lang]
        if t then
            local l = utf8len(t)
            if l > longest then longest = l; longestId = id end
            assert(l <= limit, lang .. " label too long: " .. id .. " (" .. l .. "): " .. t)
        end
    end
    print("longest " .. lang .. ": " .. longest .. " (" .. (longestId or "-") .. ")")
end

print("Label fit: OK")