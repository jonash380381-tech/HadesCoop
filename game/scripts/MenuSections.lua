-- Pure helper for menu section grouping and paging.

---@class MenuSections
local MenuSections = {}

MenuSections.SECTIONS = {
    { name = "Coop", entries = { "SafeMode", "TextLabels", "Player1Outline", "Player2Outline", "SharedHealth", "Keepsake", "Aspect", "Weapon", "AspectValue", "ReviveTimer", "ReviveOnClear" } },
    { name = "Difficulty", entries = { "EnemyScaling", "EnemyHealth", "EnemyDamage", "EnemyPreset" } },
}

function MenuSections.GetSections()
    return MenuSections.SECTIONS
end

function MenuSections.FlatEntries()
    local out = {}
    for _, section in ipairs(MenuSections.SECTIONS) do
        out[#out + 1] = { type = "heading", name = section.name }
        for _, entry in ipairs(section.entries) do
            out[#out + 1] = { type = "entry", name = entry }
        end
    end
    return out
end

function MenuSections.Page(entries, pageSize, pageIndex)
    pageSize = tonumber(pageSize) or 1
    if pageSize < 1 then pageSize = 1 end
    pageIndex = tonumber(pageIndex) or 0
    if pageIndex < 0 then pageIndex = 0 end
    local start = pageIndex * pageSize + 1
    local out = {}
    for i = start, start + pageSize - 1 do
        if entries[i] then
            out[#out + 1] = entries[i]
        end
    end
    return out
end

function MenuSections.TotalPages(entries, pageSize)
    pageSize = tonumber(pageSize) or 1
    if pageSize < 1 then pageSize = 1 end
    local n = #entries
    return math.ceil(n / pageSize)
end

return MenuSections