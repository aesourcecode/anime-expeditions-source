--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ColorGradientEditor/Presets  -  the colour over life editor's Presets page: built-in sequences
    that are hard to build by hand and the user's own, each a tile (strip, name, stop count), two
    to a row, scrolling.
      Presets.BUILT_IN -> { { name, sequence } }   each runs bright to dark, the way an effect cools
      Presets.stored(settings) -> store            the user's own, in the plugin setting SAVED_SETTING
                                                    (in memory where there is none)
        store.get() -> { { name, sequence } }
        store.add(sequence)                        named "Saved N", the first N free
        store.remove(index)
      Presets.build(parent, order, handlers) -> page
        handlers.onPick(sequence)   a tile pressed
        handlers.onSave()           "+ Save this one" pressed
        handlers.onRemove(index)    a saved tile pressed with the right button
        page.frame
        page:set(saved, current)    the saved tiles, and the ring on the tile that holds `current`
        page:pick(kind, index), page:save(), page:remove(index)
                                    what a tile ("built" or "saved"), "+" or a right press does (for checks)
]]

local UIBuilder = script.Parent.Parent.UIBuilder
local W = require(UIBuilder.Widgets)
local C = require(UIBuilder.Constants)
local TypeScale = require(UIBuilder.TypeScale)
local ColorMath = require(UIBuilder.ThemeModes.ColorMath)
local LAYOUT = C.LAYOUT

local Presets = {}

local SAVED_SETTING = "ColorSequencePresets"
local MOST_SAVED = 24
local TILE_GAP = 8
local STRIP_HEIGHT = 22
local TILE_PAD = 6
-- How many rows of tiles the page shows before it scrolls.
local ROWS_SHOWN = 5

-- { name, { { percent, "#hex" } } }: written as a colour stop list reads.
local BUILT_IN = {
    {
        "Rainbow",
        {
            { 0, "ff2a2a" },
            { 17, "ff9a1f" },
            { 33, "ffe83a" },
            { 50, "3ddc5a" },
            { 67, "2fb8ff" },
            { 83, "5a5cff" },
            { 100, "c13dff" }
        }
    },
    {
        "Fire",
        {
            { 0, "fff7d6" },
            { 12, "ffe27a" },
            { 30, "ffae3d" },
            { 50, "ff6a1f" },
            { 70, "c8321a" },
            { 88, "4a1c14" },
            { 100, "1c1614" }
        }
    },
    { "Embers", { { 0, "ffd08a" }, { 30, "ff7a2a" }, { 60, "c2361c" }, { 100, "3a1a14" } } },
    { "Plasma", { { 0, "ffffff" }, { 20, "f2a6ff" }, { 45, "c04dff" }, { 70, "6a2bff" }, { 100, "1b0d4a" } } },
    { "Ice", { { 0, "ffffff" }, { 25, "c8f4ff" }, { 50, "6fd6ff" }, { 75, "2a7fff" }, { 100, "0c2a6b" } } },
    { "Electric", { { 0, "ffffff" }, { 15, "b8f6ff" }, { 40, "3ad6ff" }, { 70, "3a6bff" }, { 100, "7a2bff" } } },
    { "Toxic", { { 0, "f4ffb0" }, { 30, "b6ff3a" }, { 60, "3fd64a" }, { 85, "136b2a" }, { 100, "0b1f10" } } },
    { "Lava", { { 0, "fff2a8" }, { 20, "ffb23a" }, { 45, "ff4a1a" }, { 70, "8a1408" }, { 100, "1a0a08" } } },
    { "Sunset", { { 0, "ffe08a" }, { 30, "ff9a5a" }, { 60, "ff4f7a" }, { 85, "7a2fa0" }, { 100, "2a1440" } } },
    { "Holy", { { 0, "ffffff" }, { 30, "fff3c2" }, { 60, "ffd36a" }, { 85, "c98a2a" }, { 100, "5a3a14" } } },
    { "Aurora", { { 0, "c8ffe0" }, { 25, "3dffa8" }, { 50, "2ad6d6" }, { 75, "3a6bff" }, { 100, "a03dff" } } },
    { "Void", { { 0, "e9c8ff" }, { 30, "9a4dff" }, { 60, "4a1a8a" }, { 100, "14081f" } } },
    { "Smoke", { { 0, "d9d6d0" }, { 40, "8f8a84" }, { 75, "4a4642" }, { 100, "1c1a19" } } },
    { "Ocean", { { 0, "e0fbff" }, { 30, "6fe0e8" }, { 60, "1f9ab8" }, { 100, "0c3a6b" } } }
}

Presets.BUILT_IN = {}
for _, entry in ipairs(BUILT_IN) do
    local keypoints = {}
    for _, stop in ipairs(entry[2]) do
        table.insert(keypoints, ColorSequenceKeypoint.new(stop[1] / 100, ColorMath.fromHex(stop[2])))
    end
    table.insert(Presets.BUILT_IN, { name = entry[1], sequence = ColorSequence.new(keypoints) })
end

-- A sequence as the setting keeps it: { { time, "#hex" } }, and back (nil when
-- unreadable).
local function toStored(sequence)
    local stops = {}
    for _, keypoint in ipairs(sequence.Keypoints) do
        table.insert(stops, { keypoint.Time, ColorMath.toHex(keypoint.Value) })
    end
    return stops
end

local function fromStored(stops)
    if type(stops) ~= "table" or #stops < 2 then
        return nil
    end
    local keypoints = {}
    for _, stop in ipairs(stops) do
        local color = type(stop) == "table"
            and type(stop[1]) == "number"
            and type(stop[2]) == "string"
            and ColorMath.fromHex(stop[2])
        if not color then
            return nil
        end
        table.insert(keypoints, ColorSequenceKeypoint.new(math.clamp(stop[1], 0, 1), color))
    end
    local made, sequence = pcall(ColorSequence.new, keypoints)
    return made and sequence or nil
end

function Presets.stored(settings)
    local held = nil
    local store = {}
    local function write()
        if not settings then
            return
        end
        local entries = {}
        for _, entry in ipairs(held) do
            table.insert(entries, { name = entry.name, stops = toStored(entry.sequence) })
        end
        pcall(function()
            settings:SetSetting(SAVED_SETTING, entries)
        end)
    end
    function store.get()
        if held then
            return held
        end
        held = {}
        local ok, entries = false, nil
        if settings then
            ok, entries = pcall(function()
                return settings:GetSetting(SAVED_SETTING)
            end)
        end
        if ok and type(entries) == "table" then
            for _, entry in ipairs(entries) do
                local sequence = type(entry) == "table" and type(entry.name) == "string" and fromStored(entry.stops)
                if sequence then
                    table.insert(held, { name = entry.name, sequence = sequence })
                end
            end
        end
        return held
    end
    function store.add(sequence)
        local list = store.get()
        local taken = {}
        for _, entry in ipairs(list) do
            taken[entry.name] = true
        end
        local number = 1
        while taken["Saved " .. number] do
            number += 1
        end
        table.insert(list, { name = "Saved " .. number, sequence = sequence })
        while #list > MOST_SAVED do
            table.remove(list, 1)
        end
        write()
    end
    function store.remove(index)
        table.remove(store.get(), index)
        write()
    end
    return store
end

-- A tile: the sequence's strip, its name, how many stops, and a ring when it is the one
-- loaded.
local function makeTile(grid, name, sequence, order)
    local tile = Instance.new("TextButton")
    tile.Name = "Tile"
    tile.Text = ""
    tile.AutoButtonColor = false
    tile.BorderSizePixel = 0
    tile.LayoutOrder = order
    W.paint(tile, "BackgroundColor3", "Field")
    tile.Parent = grid
    W.addCorner(tile)
    W.addStroke(tile)
    local strip = Instance.new("Frame")
    strip.Name = "Strip"
    strip.BackgroundColor3 = Color3.new(1, 1, 1)
    strip.BorderSizePixel = 0
    strip.Position = UDim2.fromOffset(TILE_PAD, TILE_PAD)
    strip.Size = UDim2.new(1, -TILE_PAD * 2, 0, STRIP_HEIGHT)
    strip:SetAttribute("_noColorRemap", true)
    strip.Parent = tile
    W.addCorner(strip, UDim.new(0, 3))
    local ramp = Instance.new("UIGradient")
    ramp.Color = sequence
    ramp.Parent = strip
    local label = Instance.new("TextLabel")
    label.Name = "Title"
    label.BackgroundTransparency = 1
    label.Text = name
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextTruncate = Enum.TextTruncate.AtEnd
    label.Position = UDim2.new(0, TILE_PAD, 0, TILE_PAD + STRIP_HEIGHT)
    label.Size = UDim2.new(1, -TILE_PAD * 2 - 18, 1, -(TILE_PAD + STRIP_HEIGHT))
    TypeScale.style(label, "Label")
    W.paint(label, "TextColor3", "TextLabel")
    label.Parent = tile
    local count = label:Clone()
    count.Name = "Count"
    count.Text = tostring(#sequence.Keypoints)
    count.TextXAlignment = Enum.TextXAlignment.Right
    count.AnchorPoint = Vector2.new(1, 0)
    count.Position = UDim2.new(1, -TILE_PAD, 0, TILE_PAD + STRIP_HEIGHT)
    count.Size = UDim2.new(0, 18, 1, -(TILE_PAD + STRIP_HEIGHT))
    TypeScale.style(count, "Caption")
    W.paint(count, "TextColor3", "TextSecondary")
    count.Parent = tile
    -- A frame of its own around the tile: an object draws one UIStroke, and the tile has
    -- its outline.
    local ring = Instance.new("Frame")
    ring.Name = "Picked"
    ring.BackgroundTransparency = 1
    ring.Position = UDim2.fromOffset(-3, -3)
    ring.Size = UDim2.new(1, 6, 1, 6)
    ring.Visible = false
    ring.Parent = tile
    W.addCorner(ring)
    local ringStroke = Instance.new("UIStroke")
    ringStroke.Thickness = 2
    W.paint(ringStroke, "Color", "Accent")
    ringStroke.Parent = ring
    return tile
end

-- A section: its caption and a grid of tiles two to a row.
local function makeSection(page, name, title, order)
    local caption = Instance.new("TextLabel")
    caption.Name = name .. "Caption"
    caption.BackgroundTransparency = 1
    caption.Text = title
    caption.TextXAlignment = Enum.TextXAlignment.Left
    caption.LayoutOrder = order
    W.lay(caption, "Size", function()
        return UDim2.new(1, 0, 0, LAYOUT.Text + 6)
    end)
    TypeScale.style(caption, "Caption")
    W.paint(caption, "TextColor3", "TextSecondary")
    caption.Parent = page
    local grid = Instance.new("Frame")
    grid.Name = name
    grid.BackgroundTransparency = 1
    grid.AutomaticSize = Enum.AutomaticSize.Y
    grid.Size = UDim2.fromScale(1, 0)
    grid.LayoutOrder = order + 1
    grid.Parent = page
    local layout = Instance.new("UIGridLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.CellPadding = UDim2.fromOffset(TILE_GAP, TILE_GAP)
    W.lay(layout, "CellSize", function()
        return UDim2.new(0.5, -TILE_GAP / 2, 0, TILE_PAD * 2 + STRIP_HEIGHT + LAYOUT.Text + 6)
    end)
    layout.Parent = grid
    return grid
end

function Presets.build(parent, order, handlers)
    local page = Instance.new("ScrollingFrame")
    page.Name = "Presets"
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 3
    page.ScrollingDirection = Enum.ScrollingDirection.Y
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.CanvasSize = UDim2.new()
    page.LayoutOrder = order
    W.lay(page, "Size", function()
        local tile = TILE_PAD * 2 + STRIP_HEIGHT + LAYOUT.Text + 6
        return UDim2.new(1, 0, 0, ROWS_SHOWN * (tile + TILE_GAP) + LAYOUT.Text + 6)
    end)
    W.paint(page, "ScrollBarImageColor3", "TextSecondary")
    page.Parent = parent
    W.addListLayout(page, "RowGap")
    W.addPadding(page, 0, 8, 0, 4)

    local built = makeSection(page, "BuiltIn", "Built in", 1)
    local tiles = {}
    for index, preset in ipairs(Presets.BUILT_IN) do
        local tile = makeTile(built, preset.name, preset.sequence, index)
        tile.Activated:Connect(function()
            handlers.onPick(preset.sequence)
        end)
        table.insert(tiles, { tile = tile, sequence = preset.sequence })
    end
    local saved = makeSection(page, "Saved", "Saved", 3)
    local add = Instance.new("TextButton")
    add.Name = "Add"
    add.BackgroundTransparency = 1
    add.Text = "+ Save this one"
    add.LayoutOrder = 10000
    TypeScale.style(add, "Label")
    W.paint(add, "TextColor3", "TextSecondary")
    add.Parent = saved
    W.addCorner(add)
    W.addStroke(add)
    add.Activated:Connect(handlers.onSave)

    local savedTiles = {}
    local savedList = {}
    local shown = nil
    local view = { frame = page }
    function view:set(list, current)
        local names = {}
        for index, entry in ipairs(list) do
            names[index] = entry.name
        end
        local key = table.concat(names, "\n")
        if key ~= shown or #list ~= #savedTiles then
            shown = key
            for _, entry in ipairs(savedTiles) do
                entry.tile:Destroy()
            end
            savedTiles = {}
            for index, entry in ipairs(list) do
                local tile = makeTile(saved, entry.name, entry.sequence, index)
                tile.Activated:Connect(function()
                    handlers.onPick(entry.sequence)
                end)
                tile.MouseButton2Click:Connect(function()
                    handlers.onRemove(index)
                end)
                table.insert(savedTiles, { tile = tile, sequence = entry.sequence })
            end
        end
        savedList = list
        for _, group in ipairs({ tiles, savedTiles }) do
            for _, entry in ipairs(group) do
                entry.tile.Picked.Visible = current ~= nil and entry.sequence == current
            end
        end
    end
    function view:pick(kind, index)
        local entry = kind == "saved" and savedList[index] or Presets.BUILT_IN[index]
        if entry then
            handlers.onPick(entry.sequence)
        end
    end
    function view:save()
        handlers.onSave()
    end
    function view:remove(index)
        handlers.onRemove(index)
    end
    return view
end

return Presets
