--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    GridText: what a typed Grid means for a texture, and how a grid is written out. A sheet is
    columns x rows of frames, read row by row. No Roblox API.
      GridText.parse(text) -> ok, columns, rows
          "4" or "4x4"                 -> true, 4, 4    a square sheet of 4 x 4 frames
          "3x2", "3 x 2", "3, 2"       -> true, 3, 2    three frames across, two down
          "", "0", "0x0", "1", "1x1", "none" -> true, nil   no grid: a static texture
          anything else                -> false
      GridText.of(entry) -> columns, rows     an inventory entry's grid, nil for a static texture.
          `grid` is the columns; `gridRows` is stored only for a sheet that is not square.
      GridText.format(columns, rows) -> the text a Grid field shows: "4", "3x2", "" for no grid
      GridText.label(columns, rows) -> "4x4", "3x2": the grid named in full
    Neither side is longer than GridText.MAX, the Dissect tool's limit.
]]

local GridText = {}

GridText.MAX = 64

local NO_GRID = { [""] = true, ["0"] = true, ["0x0"] = true, none = true }

function GridText.parse(text)
    local raw = string.lower((string.gsub(tostring(text or ""), "%s", "")))
    -- The times sign is what a tile's badge shows; a comma is the Particles section's own
    -- form.
    raw = string.gsub(raw, "\u{00D7}", "x")
    raw = string.gsub(raw, ",", "x")
    if NO_GRID[raw] then
        return true, nil, nil
    end
    local columns, rows = string.match(raw, "^(%d+)x(%d+)$")
    if not columns then
        columns = string.match(raw, "^(%d+)$")
        rows = columns
    end
    columns = tonumber(columns)
    rows = tonumber(rows)
    if not columns or not rows then
        return false, nil, nil
    end
    if columns < 1 or rows < 1 or columns > GridText.MAX or rows > GridText.MAX then
        return false, nil, nil
    end
    -- One frame is no sheet.
    if columns * rows < 2 then
        return true, nil, nil
    end
    return true, columns, rows
end

function GridText.of(entry)
    local columns = entry.grid
    if type(columns) ~= "number" then
        return nil, nil
    end
    local rows = entry.gridRows
    if type(rows) ~= "number" then
        rows = columns
    end
    if columns < 1 or rows < 1 or columns * rows < 2 then
        return nil, nil
    end
    return columns, rows
end

function GridText.format(columns, rows)
    if not columns then
        return ""
    end
    if rows == nil or rows == columns then
        return tostring(columns)
    end
    return columns .. "x" .. rows
end

function GridText.label(columns, rows)
    return columns .. "x" .. (rows or columns)
end

return GridText
