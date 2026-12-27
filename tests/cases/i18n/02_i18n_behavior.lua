-- Assumed Hades GetDisplayName behavior, pinned down so the rest of the mod
-- can rely on it. Real Hades behavior must be confirmed in game.
local en = {
    MissingKey = "Fallback English",
    WithParam = "Value: {ParamValue}",
    NoParam = "No placeholder here",
}
local ru = {
    WithParam = "Значение: {ParamValue}",
}

local function GetDisplayName(args)
    if type(args) ~= "table" or type(args.Text) ~= "string" then
        return nil
    end
    local lang = args.Lang or "ru"
    local table = (lang == "ru") and ru or en
    local text = table[args.Text]
    if text == nil then
        text = en[args.Text]
    end
    if text == nil then
        return nil
    end
    if args.Param ~= nil and text:find("{ParamValue}", 1, true) then
        text = text:gsub("{ParamValue}", tostring(args.Param), 1)
    end
    return text
end

-- Fallback to English when a key is missing in the requested language.
assert(GetDisplayName({ Text = "MissingKey", Lang = "ru" }) == "Fallback English",
    "missing key must fall back to English")

-- Placeholder is substituted when Param is provided.
assert(GetDisplayName({ Text = "WithParam", Lang = "ru", Param = 5 }) == "Значение: 5",
    "placeholder must be substituted")

-- Missing placeholder stays unreplaced when Param is absent.
assert(GetDisplayName({ Text = "WithParam", Lang = "en" }) == "Value: {ParamValue}",
    "missing Param leaves placeholder")

-- A key with no placeholder is returned unchanged.
assert(GetDisplayName({ Text = "NoParam", Lang = "ru" }) == "No placeholder here",
    "no-placeholder key falls back to English")

-- Nil key returns nil.
assert(GetDisplayName(nil) == nil, "nil args return nil")
assert(GetDisplayName({}) == nil, "missing Text returns nil")
assert(GetDisplayName({ Text = "UnknownKey", Lang = "en" }) == nil, "unknown key returns nil")

print("PASS i18n behavior assumptions")