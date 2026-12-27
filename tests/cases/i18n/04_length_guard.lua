local f = assert(io.open("game/scripts/Localization.sjson", "r"))
local src = f:read("*a")
f:close()

-- track current language
local currentLang = nil
local entries = {} -- id -> { lang -> text }
local currentId = nil

for line in src:gmatch("[^\n]*") do
    local lang = line:match('lang%s*=%s*"([A-Za-z]+)"')
    if lang then currentLang = lang end
    local id = line:match('Id%s*=%s*"([^"]+)"')
    if id then currentId = id end
    local dn = line:match('DisplayName%s*=%s*"([^"]*)"')
    if dn and currentId and currentLang then
        entries[currentId] = entries[currentId] or {}
        entries[currentId][currentLang] = dn
    end
end

local function utf8len(s)
    local n = 0
    for i = 1, #s do
        if s:byte(i) >= 0xC0 or s:byte(i) < 0x80 then
            -- count lead bytes and ASCII
            if s:byte(i) < 0x80 or s:byte(i) >= 0xC0 then
                n = n + 1
            end
        end
    end
    -- simpler: count bytes that are not continuation bytes
    n = 0
    for i = 1, #s do
        if bit32.band(s:byte(i), 0xC0) ~= 0x80 then
            n = n + 1
        end
    end
    return n
end

local failures = {}
for id, langs in pairs(entries) do
    if id:match("^CoopMenu_") then
    local en = langs["en"]
    if en then
        local enLen = utf8len(en)
        for lang, text in pairs(langs) do
            local tLen = utf8len(text)
            if enLen <= 40 and tLen > 40 then
                failures[#failures+1] = id .. " [" .. lang .. "] too long (" .. tLen .. "): " .. text
            elseif enLen > 0 and tLen / enLen > 1.6 then
                failures[#failures+1] = id .. " [" .. lang .. "] ratio " .. string.format("%.2f", tLen/enLen) .. ": " .. text
            end
        end
    end
    end
end

if #failures > 0 then
    for _, msg in ipairs(failures) do
        print("LENGTH GUARD: " .. msg)
    end
    error("length guard: " .. #failures .. " violations")
end

print("Length guard: OK")