-- Number formatting helper for localization.

---@class NumberFormat
local NumberFormat = {}

local COMMA_LANGS = { de = true, es = true, fr = true, it = true, pl = true, ru = true }
local DOT_LANGS = { en = true, ja = true, ko = true }

local function normalizeLang(lang)
    if type(lang) ~= "string" then
        return "en"
    end
    if COMMA_LANGS[lang] or DOT_LANGS[lang] then
        return lang
    end
    return "en"
end

function NumberFormat.Separator(lang)
    lang = normalizeLang(lang)
    if COMMA_LANGS[lang] then
        return ","
    end
    return "."
end

function NumberFormat.FormatNumber(value, lang)
    lang = normalizeLang(lang)
    local num = tonumber(value)
    if num == nil then
        num = 0
    end
    local text
    if num == math.floor(num) then
        text = string.format("%.1f", num)
    else
        text = tostring(num)
    end
    local sep = NumberFormat.Separator(lang)
    text = text:gsub("%.", sep, 1)
    return text
end

function NumberFormat.FormatMultiplier(value, lang)
    return NumberFormat.FormatNumber(value, lang) .. "x"
end

return NumberFormat