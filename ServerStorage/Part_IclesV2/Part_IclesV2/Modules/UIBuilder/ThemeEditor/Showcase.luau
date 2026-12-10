--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Showcase  -  the Theme Editor's Preview: one of each kind of control the plugin draws, built by
    the same widget builders, so a theme is seen whole in one place. ThemeWiring draws it in the
    draft, apart from the UI (UIBuilder.buildAside). Nothing in it writes anything: a switch or a
    segment only shows its other state.
    Returns build(screenGui) -> refs: ThemePreview (the panel), ThemePreviewClose.
]]

local C = require(script.Parent.Parent.Constants)
local W = require(script.Parent.Parent.Widgets)
local TypeScale = require(script.Parent.Parent.TypeScale)
local PanelSizes = require(script.Parent.Parent.PanelSizes)
local LAYOUT = C.LAYOUT

-- Rows of the sample list, enough that it scrolls.
local LIST_ROWS = { "Spark", "Ember", "Smoke trail", "Shockwave", "Dust ring", "Glint" }
-- The status line's words, by the role they show.
local STATUS = { { "Success", "Saved" }, { "Warning", "Unsaved changes" }, { "Danger", "Not shared" } }
-- The sample colour, a user colour the theme never repaints.
local SAMPLE_COLOR = Color3.fromRGB(255, 140, 66)

local function labelWidth()
    return PanelSizes.get().SettingsLabel
end

-- Where a row's control starts: past the label column.
local function controlLeft()
    return labelWidth() + LAYOUT.LabelGap
end

-- Lays a row's control from the label column to the row's end (it follows the layout).
local function afterLabel(control)
    W.layProps(control, function()
        local offset = controlLeft()
        return { Position = UDim2.new(0, offset, 0, 0), Size = UDim2.new(1, -offset, 1, 0) }
    end)
end

local function dropdownRow(body, name, labelText, options, current, order)
    local row = W.makeRowFrame(body, name, order)
    W.makeRowLabel(row, labelText, labelWidth)
    local _, wrap = W.makeDropdown(name, row, options, current)
    afterLabel(wrap)
end

local function switchRow(body, name, labelText, on, order)
    local toggle = W.makeSwitchRow(body, name, labelText, order)
    toggle:SetAttribute("IsOn", on)
end

-- A segment strip with one segment lit; a press lights another.
local function segmentRow(body, labelText, names, lit, order)
    local row = W.makeRowFrame(body, "Segments", order)
    W.makeRowLabel(row, labelText, labelWidth)
    local strip = W.makeSegmentStrip(row, "Choices")
    afterLabel(strip)
    local segments = {}
    for index, name in ipairs(names) do
        local segment = W.makeSegment(strip, name, name, index, { fill = true })
        segments[name] = segment
        W.paintSegment(segment, name == lit)
        segment.Activated:Connect(function()
            for other, button in pairs(segments) do
                W.paintSegment(button, other == name)
            end
        end)
    end
end

local function colorRow(body, order)
    local row = W.makeRowFrame(body, "Colour", order)
    W.makeRowLabel(row, "Colour", labelWidth)
    local swatch = Instance.new("Frame")
    swatch.Name = "Swatch"
    swatch.BorderSizePixel = 0
    swatch.BackgroundColor3 = SAMPLE_COLOR
    swatch.AnchorPoint = Vector2.new(0, 0.5)
    W.layProps(swatch, function()
        return { Position = UDim2.new(0, controlLeft(), 0.5, 0), Size = UDim2.new(0, LAYOUT.Swatch, 0, LAYOUT.Swatch) }
    end)
    swatch:SetAttribute("_noColorRemap", true)
    swatch.Parent = row
    W.addCorner(swatch)
    W.addStroke(swatch)
    local _, field = W.makeTextField(row, "Hex", C.color3ToHex(SAMPLE_COLOR), Enum.TextXAlignment.Left)
    W.layProps(field, function()
        local from = controlLeft() + LAYOUT.Swatch + LAYOUT.LabelGap
        return { Position = UDim2.new(0, from, 0, 0), Size = UDim2.new(1, -from, 1, 0) }
    end)
end

local function sliderRow(body, order)
    local row = W.makeRowFrame(body, "Size", order)
    W.makeRowLabel(row, "Size", labelWidth)
    local holder = Instance.new("Frame")
    holder.Name = "SliderHolder"
    holder.BackgroundTransparency = 1
    afterLabel(holder)
    holder.Parent = row
    W.makeSlider(holder, 0, 10, 4, nil, "%.1f")
end

local function statusLine(panel, order)
    local row = W.makeRowFrame(panel, "Status", order)
    W.addListLayout(row, function()
        return LAYOUT.LabelGap * 2
    end, Enum.FillDirection.Horizontal)
    for index, spec in ipairs(STATUS) do
        local text = Instance.new("TextLabel")
        text.Name = spec[1]
        text.BackgroundTransparency = 1
        text.Text = spec[2]
        text.AutomaticSize = Enum.AutomaticSize.X
        text.Size = UDim2.new(0, 0, 1, 0)
        text.LayoutOrder = index
        TypeScale.style(text, "Caption")
        W.paint(text, "TextColor3", spec[1])
        text.Parent = row
    end
end

-- "Draft" in the title bar, left of the close button: what the panel shows is not saved.
local function draftTag(header)
    local tag = Instance.new("TextLabel")
    tag.Name = "Draft"
    tag.Text = "Draft"
    tag.BorderSizePixel = 0
    tag.AnchorPoint = Vector2.new(1, 0.5)
    tag.AutomaticSize = Enum.AutomaticSize.X
    W.layProps(tag, function()
        return {
            Position = UDim2.new(1, -(LAYOUT.IconSlot + LAYOUT.LabelGap), 0.5, 0),
            Size = UDim2.new(0, 0, 0, LAYOUT.Row - 10)
        }
    end)
    tag.ZIndex = 3
    TypeScale.style(tag, "Caption")
    W.paint(tag, "BackgroundColor3", "Accent")
    W.paint(tag, "TextColor3", "OnAccent")
    W.addCorner(tag)
    W.addPadding(tag, 6, 6, 0, 0)
    tag.Parent = header
end

-- A short list that scrolls, for the scroll bar and a list's rows.
local function sampleList(panel, order)
    local list = Instance.new("ScrollingFrame")
    list.Name = "List"
    list.BackgroundTransparency = 1
    list.BorderSizePixel = 0
    W.lay(list, "Size", function()
        return UDim2.new(1, 0, 0, LAYOUT.Row * 3 + LAYOUT.RowGap * 2)
    end)
    list.CanvasSize = UDim2.new(0, 0, 0, 0)
    list.AutomaticCanvasSize = Enum.AutomaticSize.Y
    list.ScrollBarThickness = 3
    list.ScrollBarImageColor3 = C.T.ScrollBar
    list.LayoutOrder = order
    list.Parent = panel
    table.insert(W.getThemed().scrollbars, list)
    W.addListLayout(list, "RowGap")
    for index, name in ipairs(LIST_ROWS) do
        local row = W.makeRowFrame(list, "Item" .. index, index)
        local label = W.makeRowLabel(row, name, 0)
        label.Size = UDim2.new(1, -8, 1, 0)
    end
end

return function(screenGui)
    local panel = W.makePanel(screenGui, "ThemePreview", function()
        return PanelSizes.get().Settings + 100
    end)
    panel.ZIndex = 5
    local bar = W.makeTitleBar(panel, "Preview", 0)
    W.makeDraggable(panel, bar.dragHandle)
    draftTag(bar.header)

    local _, search = W.makeSearchField(panel, "ShowcaseSearch", "Search properties...")
    search.LayoutOrder = 1

    local _, typeBody = W.makeSection(panel, "Particles", 2, false, nil, 1)
    local _, emission = W.makeSection(typeBody, "Emission", 1, false, nil, 2)
    dropdownRow(emission, "Mode", "Mode", { "Emit", "Stream", "Burst" }, "Emit", 1)
    W.makeNumberRow(emission, "Rate", "Rate", "24", labelWidth, 2)
    switchRow(emission, "Loop", "Loop", true, 3)
    switchRow(emission, "Enabled", "Enabled", false, 4)
    sliderRow(emission, 5)
    local _, look = W.makeSection(typeBody, "Appearance", 2, false, nil, 2)
    segmentRow(look, "View", { "Tilted", "Front", "On Top" }, "Front", 1)
    colorRow(look, 2)
    local texture = W.makeNumberRow(look, "Texture", "Texture", "rbxassetid://", labelWidth, 3)
    texture.TextXAlignment = Enum.TextXAlignment.Left

    W.makeDivider(panel, 3)
    W.makeButtonRow(panel, "Actions", {
        { name = "Emit", text = "Emit" },
        { name = "Clear", text = "Clear" }
    }, 4)
    W.makeButtonRow(panel, "Roles", {
        { name = "Apply", text = "Apply", role = "Success" },
        { name = "Reset", text = "Reset", role = "Danger" }
    }, 5)
    statusLine(panel, 6)
    sampleList(panel, 7)

    return { ThemePreview = panel, ThemePreviewClose = bar.close }
end
