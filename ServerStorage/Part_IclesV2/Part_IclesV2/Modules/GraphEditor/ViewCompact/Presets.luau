--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ViewCompact/Presets  -  the Presets page of the compact graph window: every preset curve as a
    tile with its name under it, in a grid that wraps to the window's width and scrolls. As many
    columns as fit at the metrics' tile size, each tile then grown to fill the row (square, its
    curve drawn again at the new size).
      Presets.build(parent, metrics, T, onPick) -> page
        onPick(index) runs on a click, with the preset's index in Constants.PRESETS.
    The page is hidden as built; the view shows it on the plot's surface in place of the plot,
    so a tile is a field-coloured card on that sunken surface.
]]

local C = require(script.Parent.Parent.Constants)
local PresetThumb = require(script.Parent.Parent.PresetThumb)
local UIBuilder = script.Parent.Parent.Parent.UIBuilder
local UIConstants = require(UIBuilder.Constants)
local W = require(UIBuilder.Widgets)
local TypeScale = require(UIBuilder.TypeScale)

local SCROLLBAR = 3
local TILE_CORNER = 6
local CAPTION_GAP = 2
-- The curve sits in the middle of its tile: the name is under the tile, not inside it.
local TILE_INSET = { Left = 0.14, Width = 0.72, Top = 0.16, Height = 0.68 }

local Presets = {}

local function paintLine(line, property, role)
    W.paint(line, property, role)
end

-- Returns relay(size): lays the tile out at `size` pixels square, its curve drawn for it.
local function buildTile(page, preset, index, metrics, T, onPick)
    local cell = Instance.new("Frame")
    cell.Name = preset.name
    cell.BackgroundTransparency = 1
    cell.LayoutOrder = index
    cell.Parent = page

    local backing = Instance.new("TextButton")
    backing.Name = "Tile"
    backing.Text = ""
    backing.AutoButtonColor = false
    backing.BorderSizePixel = 0
    W.paint(backing, "BackgroundColor3", "Field")
    backing.Parent = cell
    W.addCorner(backing, UDim.new(0, TILE_CORNER))
    local outline = W.addStroke(backing)

    local curve = Instance.new("Frame")
    curve.Name = "Curve"
    curve.BackgroundTransparency = 1
    curve.ClipsDescendants = true
    curve.Size = UDim2.new(1, 0, 1, 0)
    curve.Parent = backing

    local caption = Instance.new("TextLabel")
    caption.Name = "Name"
    caption.BackgroundTransparency = 1
    caption.Text = preset.name
    caption.TextTruncate = Enum.TextTruncate.AtEnd
    TypeScale.style(caption, "Caption")
    W.paint(caption, "TextColor3", "TextSecondary")
    caption.Parent = cell

    backing.MouseEnter:Connect(function()
        if W.pointerBlocked(backing) then
            return
        end
        outline.Color = T.OutlineHover
    end)
    backing.MouseLeave:Connect(function()
        outline.Color = T.Border
    end)
    backing.Activated:Connect(function()
        onPick(index)
    end)

    local drawnAt = nil
    return function(size)
        if size == drawnAt then
            return
        end
        drawnAt = size
        backing.Size = UDim2.new(0, size, 0, size)
        caption.Position = UDim2.new(0, 0, 0, size + CAPTION_GAP)
        caption.Size = UDim2.new(0, size, 0, metrics.Caption)
        curve:ClearAllChildren()
        PresetThumb.draw(curve, preset, size, size, T, paintLine, 2, TILE_INSET)
    end
end

function Presets.build(parent, metrics, T, onPick)
    local page = Instance.new("ScrollingFrame")
    page.Name = "Presets"
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.ScrollingDirection = Enum.ScrollingDirection.Y
    page.ScrollBarThickness = SCROLLBAR
    page.ScrollBarImageColor3 = UIConstants.T.ScrollBar
    page.Visible = false
    page.Parent = parent
    table.insert(W.getThemed().scrollbars, page)

    local grid = Instance.new("UIGridLayout")
    grid.CellPadding = UDim2.new(0, metrics.TileGap, 0, metrics.TileGap)
    grid.SortOrder = Enum.SortOrder.LayoutOrder
    grid.Parent = page

    local relays = {}
    for index, preset in ipairs(C.PRESETS) do
        relays[index] = buildTile(page, preset, index, metrics, T, onPick)
    end

    -- The page's width in the UI's own units (its window, less the scroll bar, over the
    -- UI scale).
    local function fit()
        local scale = W._getScale(page)
        local room = page.AbsoluteWindowSize.X / (scale > 0 and scale or 1)
        local size = metrics.Tile
        if room > 0 then
            local gap = metrics.TileGap
            local columns = math.max(1, math.floor((room + gap) / (metrics.Tile + gap)))
            size = math.floor((room - (columns - 1) * gap) / columns)
        end
        grid.CellSize = UDim2.new(0, size, 0, size + CAPTION_GAP + metrics.Caption)
        for _, relay in ipairs(relays) do
            relay(size)
        end
    end
    page:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(fit)
    fit()
    return page
end

return Presets
