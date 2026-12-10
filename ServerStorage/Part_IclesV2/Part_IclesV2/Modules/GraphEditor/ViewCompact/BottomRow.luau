--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ViewCompact/BottomRow: the row under the plot of the compact graph window: undo and redo, the Min
    and Max of the visible range, the Smooth slider, then Cancel and Apply at the right end.
      BottomRow.build(content, editor, metrics, theme, track) -> refs, row, gap
        refs: undoBtn, redoBtn, rMinIn, rMaxIn, applyBtn (read by the mixins) and smoothSlider (a
        MiniSlider, 0 to 100: Rendering:_setSmooth); track registers the slider for RefreshTheme
        gap: the row's empty stretch, a handle the view moves the window by
    Anchored to the bottom of `content`; the flexible gap keeps Cancel and Apply right at any width.
    Controls are caption-sized at both text sizes, leaving the room to the plot.
]]

local UIBuilder = script.Parent.Parent.Parent.UIBuilder
local W = require(UIBuilder.Widgets)
local TypeScale = require(UIBuilder.TypeScale)
local MiniSlider = require(UIBuilder.MiniSlider)

local GAP = 4
-- Between the undo pair and the range fields.
local GROUP_GAP = 6
-- Between the Smooth caption and its track: half of MiniSlider's handle.
local HANDLE_ROOM = 4
-- Plain arrows: the theme fonts have no curved undo / redo arrows (they draw blank or as
-- emoji).
local UNDO_GLYPH = "\u{2190}"
local REDO_GLYPH = "\u{2192}"

local BottomRow = {}

local function makeSquareButton(row, name, glyph, order, side)
    local button = W.makeActionButton(row, name, glyph, order)
    button.Size = UDim2.new(0, side, 1, 0)
    TypeScale.style(button, "Caption")
    return button
end

-- Cancel and Apply are one fixed width: a button sized to its text ends up exactly as
-- wide as the text at a fractional UI scale, which leaves the text no margin.
local function makeFooterButton(row, name, text, order, textRole, width)
    local button = W.makeActionButton(row, name, text, order, textRole)
    button.Size = UDim2.new(0, width, 1, 0)
    TypeScale.style(button, "Caption")
    return button
end

local function makeSpacer(row, name, width, order)
    local spacer = Instance.new("Frame")
    spacer.Name = name
    spacer.BackgroundTransparency = 1
    spacer.Size = UDim2.new(0, width, 1, 0)
    spacer.LayoutOrder = order
    spacer.Parent = row
    return spacer
end

-- A caption in the row, as wide as its text.
local function makeCaption(row, name, text, order)
    local label = Instance.new("TextLabel")
    label.Name = name
    label.BackgroundTransparency = 1
    label.Text = text
    label.AutomaticSize = Enum.AutomaticSize.X
    label.Size = UDim2.new(0, 0, 1, 0)
    label.LayoutOrder = order
    TypeScale.style(label, "Caption")
    W.paint(label, "TextColor3", "TextLabel")
    label.Parent = row
    return label
end

local function makeRangeField(row, name, labelText, defaultText, width, order)
    makeCaption(row, name .. "Label", labelText, order)

    local box, field = W.makeTextField(row, name, defaultText, Enum.TextXAlignment.Right)
    TypeScale.style(box, "Caption")
    field.Size = UDim2.new(0, width, 1, 0)
    field.LayoutOrder = order + 1
    return box
end

-- The Smooth slider: how far the curve eases through its keypoints, 0 (straight lines) to
-- 100%. It answers the drag directly; the curve above redraws as it moves.
local function makeSmoothSlider(row, editor, metrics, theme, track, order)
    makeCaption(row, "SmoothLabel", "Smooth", order)
    -- Half the handle stands left of the track's start at 0%: room for it beside the
    -- caption.
    makeSpacer(row, "SmoothInset", HANDLE_ROOM, order + 1)

    local slider = MiniSlider.new(row, theme, {
        name = "Smooth",
        min = 0,
        max = 100,
        default = 0,
        fmt = "%.0f%%",
        width = metrics.SmoothSlider,
        height = metrics.BottomRow,
        labelWidth = metrics.SmoothValue
    })
    slider.frame.LayoutOrder = order + 2
    TypeScale.style(slider.label, "Caption")
    W.paint(slider.label, "TextColor3", "TextSecondary")
    track.blob(slider.track)
    track.color(slider.fill, "BackgroundColor3", "SliderFill")
    track.color(slider.handle, "BackgroundColor3", "BrightGold")
    for _, connection in ipairs(slider.conns) do
        table.insert(W.getUISConnections(), connection)
    end
    slider.onChanged = function(value)
        editor:_setSmooth(value / 100)
    end
    slider.onRelease = function()
        editor:_endSmoothDrag()
    end
    return slider
end

function BottomRow.build(content, editor, metrics, theme, track)
    local row = Instance.new("Frame")
    row.Name = "BottomRow"
    row.BackgroundTransparency = 1
    row.AnchorPoint = Vector2.new(0, 1)
    row.Position = UDim2.new(0, 0, 1, 0)
    row.Size = UDim2.new(1, 0, 0, metrics.BottomRow)
    row.Parent = content
    local list = W.addListLayout(row, GAP, Enum.FillDirection.Horizontal)
    list.VerticalAlignment = Enum.VerticalAlignment.Center

    local refs = {}
    refs.undoBtn = makeSquareButton(row, "Undo", UNDO_GLYPH, 1, metrics.BottomRow)
    refs.undoBtn.Activated:Connect(function()
        editor:_undo()
    end)
    refs.redoBtn = makeSquareButton(row, "Redo", REDO_GLYPH, 2, metrics.BottomRow)
    refs.redoBtn.Activated:Connect(function()
        editor:_redo()
    end)
    makeSpacer(row, "Gap", GROUP_GAP, 3)

    refs.rMinIn = makeRangeField(row, "Min", "Min", "0", metrics.RangeField, 4)
    refs.rMaxIn = makeRangeField(row, "Max", "Max", "1", metrics.RangeField, 6)
    for _, box in ipairs({ refs.rMinIn, refs.rMaxIn }) do
        box.FocusLost:Connect(function()
            editor:_onRange()
        end)
    end
    makeSpacer(row, "SmoothGap", GROUP_GAP, 8)
    refs.smoothSlider = makeSmoothSlider(row, editor, metrics, theme, track, 9)

    local stretch = Instance.new("TextButton")
    stretch.Name = "Stretch"
    stretch.BackgroundTransparency = 1
    stretch.Text = ""
    stretch.AutoButtonColor = false
    stretch.Size = UDim2.new(0, 0, 1, 0)
    stretch.LayoutOrder = 12
    stretch.Parent = row
    local flex = Instance.new("UIFlexItem")
    flex.FlexMode = Enum.UIFlexMode.Fill
    flex.Parent = stretch

    local cancel = makeFooterButton(row, "Cancel", "Cancel", 13, "TextSecondary", metrics.FooterButton)
    cancel.Activated:Connect(function()
        editor:Close()
    end)
    refs.applyBtn = makeFooterButton(row, "Apply", "Apply", 14, "Green", metrics.FooterButton)
    refs.applyBtn.Activated:Connect(function()
        editor:_apply()
    end)
    return refs, row, stretch
end

return BottomRow
