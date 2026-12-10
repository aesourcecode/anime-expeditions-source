local function trim(s: any): string
    if type(s) ~= "string" then
        return ""
    end
    return (s:gsub("^%s*(.-)%s*$", "%1"))
end

-- Parse Google gviz Date(...) either as a string or as a table already split by commas.
local function parseGvizDateToUnix(v: any): number?
    if type(v) == "string" then
        -- "Date(2025,10,5,0,0,0)" -- Note: MONTH IS ZERO-BASED in gviz
        local y, m, d, hh, mm, ss = v:match("^Date%((%d+),(%d+),(%d+),?(%d*),?(%d*),?(%d*)%)$")
        if not y then
            return nil
        end
        y, m, d = tonumber(y), tonumber(m), tonumber(d)
        hh, mm, ss = tonumber(hh) or 0, tonumber(mm) or 0, tonumber(ss) or 0
        m = (m or 0) + 1
        return DateTime.fromUniversalTime(y, m, d, hh, mm, ss).UnixTimestamp
    elseif type(v) == "table" and #v >= 3 then
        -- {"Date(2025","10","5","0","0","0)"}
        local yStr = tostring(v[1] or ""):gsub("^Date%(", "")
        local mStr = tostring(v[2] or "0")
        local dStr = tostring(v[3] or "1")
        local hhStr = tostring(v[4] or "0")
        local mmStr = tostring(v[5] or "0")
        local ssStr = tostring(v[6] or "0"):gsub("%)", "")

        local y = tonumber(yStr)
        local m = tonumber(mStr) or 0
        local d = tonumber(dStr) or 1
        local hh = tonumber(hhStr) or 0
        local mm = tonumber(mmStr) or 0
        local ss = tonumber(ssStr) or 0
        m = m + 1
        if not y then
            return nil
        end
        return DateTime.fromUniversalTime(y, m, d, hh, mm, ss).UnixTimestamp
    end
    return nil
end

-- Parses "DD/MM/YYYY HH:MM:SS" (e.g., 11/04/2025 15:30:00) OR gviz Date(...). Returns a
-- Unix timestamp in UTC (seconds).
local function parseUtcDateTime(s: any): number?
    -- First try gviz Date(...) variants:
    local gviz = parseGvizDateToUnix(s)
    if gviz then
        return gviz
    end

    -- Then try "DD/MM/YYYY HH:MM:SS"
    if type(s) ~= "string" then
        return nil
    end
    s = trim(s)
    if s == "" then
        return nil
    end

    local d, m, y, hh, mm, ss = s:match("^(%d+)/(%d+)/(%d+)%s+(%d+):(%d+):(%d+)$")
    if not d then
        return nil
    end

    d, m, y = tonumber(d), tonumber(m), tonumber(y)
    hh, mm, ss = tonumber(hh) or 0, tonumber(mm) or 0, tonumber(ss) or 0

    return DateTime.fromUniversalTime(y, m, d, hh, mm, ss).UnixTimestamp
end
return {
    parseUtcDateTime = parseUtcDateTime
}
