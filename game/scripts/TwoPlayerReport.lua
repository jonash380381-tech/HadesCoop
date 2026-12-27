-- Pure analyzer for two-player logs.

---@class TwoPlayerReport
local TwoPlayerReport = {}

function TwoPlayerReport.Analyze(text)
    text = text or ""
    local counts = {}
    local picks = {}
    local offers_no_owner = 0
    for line in tostring(text):gmatch("[^\n]*") do
        local event, p, chamber, detail = line:match("COOP2P|([^|]+)|(%w+)|([^|]*)|(.*)")
        if event then
            counts[event] = counts[event] or {}
            counts[event][p] = (counts[event][p] or 0) + 1
            if detail and detail ~= "" then
                picks[#picks+1] = event .. " " .. p .. " " .. detail
            end
            if p == "p0" then offers_no_owner = offers_no_owner + 1 end
        end
    end

    local lines = {}
    lines[#lines+1] = "Two-player log report"
    lines[#lines+1] = "====================="
    local mismatch = false
    for event, pc in pairs(counts) do
        local p1 = pc["p1"] or 0
        local p2 = pc["p2"] or 0
        lines[#lines+1] = string.format("%-20s p1=%d p2=%d", event, p1, p2)
        local isOffer = event:find("offered") ~= nil
        local isPick = event:find("picked") ~= nil
        if isOffer then
            if p1 > 0 and p2 == 0 then
                lines[#lines+1] = "  WARNING: " .. event .. " offered to player 1 only"
                mismatch = true
            end
            if p2 > 0 and p1 == 0 then
                lines[#lines+1] = "  WARNING: " .. event .. " offered to player 2 only"
                mismatch = true
            end
        end
        if isPick then
            local offerEvent = event:gsub("picked", "offered")
            local opc = counts[offerEvent]
            local p2offers = opc and (opc["p2"] or 0) or 0
            if p1 > 0 and p2 == 0 and p2offers > 0 then
                lines[#lines+1] = "  WARNING: " .. event .. " picked by player 1 only"
                mismatch = true
            end
        end
    end
    if offers_no_owner > 0 then
        lines[#lines+1] = "WARNING: " .. offers_no_owner .. " event(s) with no owner (p0)"
        mismatch = true
    end
    if #picks > 0 then
        lines[#lines+1] = ""
        lines[#lines+1] = "Picks:"
        for _, pk in ipairs(picks) do
            lines[#lines+1] = "  " .. pk
        end
    end
    lines[#lines+1] = ""
    if mismatch then
        lines[#lines+1] = "RESULT: MISMATCH"
    else
        lines[#lines+1] = "RESULT: OK"
    end
    return table.concat(lines, "\n"), not mismatch
end

return TwoPlayerReport