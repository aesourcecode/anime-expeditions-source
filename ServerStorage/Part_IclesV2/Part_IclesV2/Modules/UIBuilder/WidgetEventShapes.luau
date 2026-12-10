--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    WidgetEventShapes  -  the row shapes WidgetEvents builds an Events section from, in two sets:
    Classic's boxed labels and toggles, and plain property-style rows for the other modes.
    WidgetEventShapes.current() returns the set for the current mode:
      gap                                              spacing between stacked rows (pixels, or a LAYOUT key)
      note(parent, text, danger) -> TextLabel          wrapping small text; danger marks a warning
      rowSlot(parent, label) -> row, content           label on the left, content frame on the right
      header(block, text) -> label, toggle             an event's title row with its enable toggle
      summary(content) -> label, dotsButton            a line of text with a "..." button (hit filter)
      picker(content) -> label, dotsButton             an instance path with a "..." button
      valueBox(content, name, text, placeholder) -> TextBox
      scriptControls(content) -> toggle, editButton
      button(parent, name, text, kind) -> TextButton   kind: "trust" or "reset"
    Populate and EventsConnectors recolour the header, summary and picker labels with T.Gold,
    T.BrightGold and T.MutedGold, so those labels carry no theme role of their own.
]]

local C = require(script.Parent.Constants)
local W = require(script.Parent.Widgets)
local TypeScale = require(script.Parent.TypeScale)
local T = C.T
local LAYOUT = C.LAYOUT

local WidgetEventShapes = {}

local Classic = { gap = 3 }

function Classic.note(parent, text, danger)
    local lbl = Instance.new("TextLabel")
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = danger and (T.Red or T.Gold) or T.MutedGold
    lbl.Font = T.Font
    lbl.TextSize = 8
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextYAlignment = Enum.TextYAlignment.Top
    lbl.TextWrapped = true
    lbl.Size = UDim2.new(1, -8, 0, 18)
    lbl.Position = UDim2.new(0, 4, 0, 0)
    lbl.BorderSizePixel = 0
    lbl.Parent = parent
    lbl.AutomaticSize = Enum.AutomaticSize.Y
    return lbl
end

function Classic.rowSlot(parent, label)
    local row = Instance.new("Frame")
    row.BackgroundTransparency = 1
    row.BorderSizePixel = 0
    row.Size = UDim2.new(1, 0, 0, LAYOUT.RowHeight)
    row.Parent = parent
    local lblBlob = W.makeBlob("L", row, UDim2.new(0, 60, 1, 0))
    W.makeLabel("L", lblBlob, label, T.MutedGold, T.Font, 8)
    local content = Instance.new("Frame")
    content.BackgroundTransparency = 1
    content.BorderSizePixel = 0
    content.Position = UDim2.new(0, 64, 0, 0)
    content.Size = UDim2.new(1, -64, 1, 0)
    content.Parent = row
    return row, content
end

function Classic.header(block, text)
    local headerRow = Instance.new("Frame")
    headerRow.BackgroundTransparency = 1
    headerRow.BorderSizePixel = 0
    headerRow.Size = UDim2.new(1, 0, 0, LAYOUT.RowHeight)
    headerRow.LayoutOrder = 0
    headerRow.Parent = block
    local lblBlob = W.makeBlob("Lbl", headerRow, UDim2.new(1, -34, 1, 0))
    local headerLabel = W.makeLabel("L", lblBlob, text, T.Gold, T.Font, 10)
    local togBlob = W.makeBlob("TogBlob", headerRow, UDim2.new(0, 30, 1, 0))
    togBlob.Position = UDim2.new(1, -30, 0, 0)
    -- makeToggle, not makeToggleInBlob: that one wraps a blob wider than this 30 px box.
    local tog = W.makeToggle("Toggle", togBlob)
    tog.Position = UDim2.new(0.5, -14, 0.5, -8)
    return headerLabel, tog
end

function Classic.summary(content)
    local lbl = Instance.new("TextLabel")
    lbl.BackgroundTransparency = 1
    lbl.Text = "(none)"
    lbl.TextColor3 = T.MutedGold
    lbl.Font = T.Font
    lbl.TextSize = 9
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    lbl.Size = UDim2.new(1, -24, 1, 0)
    lbl.Position = UDim2.new(0, 4, 0, 0)
    lbl.Parent = content
    local dotsBtn = W.makeButton("Dots", content, "...", UDim2.new(0, 18, 1, 0), T.DarkGold)
    dotsBtn.Position = UDim2.new(1, -20, 0, 0)
    dotsBtn.TextSize = 11
    return lbl, dotsBtn
end

function Classic.picker(content)
    local pickerBlob = W.makeBlob("PickW", content, UDim2.new(1, -22, 1, 0))
    local pickerLbl = Instance.new("TextLabel")
    pickerLbl.BackgroundTransparency = 1
    -- A TextLabel has no placeholder: "(none)" in a dim colour stands for the empty
    -- state.
    pickerLbl.Text = "(none)"
    pickerLbl.TextColor3 = T.MutedGold
    pickerLbl.Font = T.Font
    pickerLbl.TextSize = 9
    pickerLbl.TextXAlignment = Enum.TextXAlignment.Left
    pickerLbl.TextTruncate = Enum.TextTruncate.AtEnd
    pickerLbl.Size = UDim2.new(1, -8, 1, 0)
    pickerLbl.Position = UDim2.new(0, 4, 0, 0)
    pickerLbl.Parent = pickerBlob
    local dotsBtn = W.makeButton("Dots", content, "...", UDim2.new(0, 18, 1, 0), T.DarkGold)
    dotsBtn.Position = UDim2.new(1, -20, 0, 0)
    dotsBtn.TextSize = 11
    return pickerLbl, dotsBtn
end

function Classic.valueBox(content, name, text, placeholder)
    local blob = W.makeBlob(name, content, UDim2.new(1, 0, 1, 0))
    local box = Instance.new("TextBox")
    box.BackgroundTransparency = 1
    box.Text = text
    box.TextColor3 = T.BrightGold
    box.Font = T.Font
    box.TextSize = 10
    box.TextXAlignment = Enum.TextXAlignment.Center
    box.ClearTextOnFocus = false
    box.Size = UDim2.new(1, -8, 1, 0)
    box.Position = UDim2.new(0, 4, 0, 0)
    if placeholder then
        box.PlaceholderText = placeholder
        box.PlaceholderColor3 = T.DarkGold
    end
    box.BorderSizePixel = 0
    box.Parent = blob
    return box
end

function Classic.scriptControls(content)
    local seBlob = W.makeBlob("ScrTog", content, UDim2.new(0, 30, 1, 0))
    local seToggle = W.makeToggle("Toggle", seBlob)
    seToggle.Position = UDim2.new(0.5, -14, 0.5, -8)
    local editBtn = W.makeButton("Edit", content, "Edit Script", UDim2.new(1, -36, 1, 0), T.MutedGold)
    editBtn.Position = UDim2.new(0, 36, 0, 0)
    editBtn.TextSize = 9
    return seToggle, editBtn
end

function Classic.button(parent, name, text, kind)
    local color = kind == "trust" and (T.Green or T.Gold) or T.Red
    local button = W.makeButton(name, parent, text, UDim2.new(1, 0, 0, LAYOUT.RowHeight), color)
    button.TextSize = 10
    return button
end

-- gap: a LAYOUT key, so the blocks' lists follow the layout (Relayout).
local Modern = { gap = "RowGap" }

function Modern.note(parent, text, danger)
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextYAlignment = Enum.TextYAlignment.Top
    label.TextWrapped = true
    label.Size = UDim2.new(1, 0, 0, 0)
    label.AutomaticSize = Enum.AutomaticSize.Y
    TypeScale.style(label, "Caption")
    W.paint(label, "TextColor3", danger and "Danger" or "TextSecondary")
    label.Parent = parent
    -- Lines up with the row labels above and below it.
    W.addPadding(label, "RowIndent", 0, 0, 0)
    return label
end

function Modern.rowSlot(parent, label)
    local content
    local row = W.makeRow(parent, label, function(rowFrame)
        content = Instance.new("Frame")
        content.Name = "Content"
        content.BackgroundTransparency = 1
        content.Parent = rowFrame
        return content
    end)
    return row, content
end

function Modern.header(block, text)
    local toggle, row, label = W.makeSwitchRow(block, "Toggle", text, 0)
    row.Name = "Header"
    W.layProps(label, function()
        return {
            Position = UDim2.new(0, LAYOUT.RowIndent, 0, 0),
            Size = UDim2.new(1, -(LAYOUT.RowIndent + LAYOUT.ToggleWidth + LAYOUT.LabelGap), 1, 0)
        }
    end)
    -- Painted again after makeSwitchRow's label role: the later paint is the one a theme
    -- change keeps.
    W.paint(label, "TextColor3", "TextHeading")
    return label, toggle
end

-- A field showing a line of text, with the "more" button inside its right end.
local function makeTextWithDots(content, name)
    local field = W.makeBlob(name, content, UDim2.new(1, 0, 1, 0))

    local label = Instance.new("TextLabel")
    label.Name = "Text"
    label.BackgroundTransparency = 1
    label.Text = "(none)"
    label.TextColor3 = T.MutedGold
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextTruncate = Enum.TextTruncate.AtEnd
    W.layProps(label, function()
        return {
            Position = UDim2.new(0, LAYOUT.FieldPad, 0, 0),
            Size = UDim2.new(1, -(LAYOUT.FieldPad + LAYOUT.IconSlot), 1, 0)
        }
    end)
    TypeScale.style(label, "Value")
    label.Parent = field

    local dots = Instance.new("TextButton")
    dots.Name = "Dots"
    dots.BackgroundTransparency = 1
    dots.Text = "\u{22EF}"
    W.layProps(dots, function()
        return { Position = UDim2.new(1, -LAYOUT.IconSlot, 0, 0), Size = UDim2.new(0, LAYOUT.IconSlot, 1, 0) }
    end)
    TypeScale.style(dots, "Glyph")
    W.paint(dots, "TextColor3", "TextSecondary")
    dots.Parent = field
    W.wireFieldStates(field)
    return label, dots
end

function Modern.summary(content)
    return makeTextWithDots(content, "Summary")
end

function Modern.picker(content)
    return makeTextWithDots(content, "PickW")
end

function Modern.valueBox(content, name, text, placeholder)
    local box, field = W.makeTextField(content, name, text, Enum.TextXAlignment.Left)
    field.Size = UDim2.new(1, 0, 1, 0)
    if placeholder then
        box.PlaceholderText = placeholder
    end
    return box
end

function Modern.scriptControls(content)
    local toggle = W.makeToggle("Toggle", content, true)
    toggle.AnchorPoint = Vector2.new(0, 0.5)
    toggle.Position = UDim2.new(0, 0, 0.5, 0)

    local edit = W.makeActionButton(content, "Edit", "Edit Script", 0)
    W.layProps(edit, function()
        local offset = LAYOUT.ToggleWidth + LAYOUT.LabelGap
        return { Position = UDim2.new(0, offset, 0, 0), Size = UDim2.new(1, -offset, 1, 0) }
    end)
    return toggle, edit
end

function Modern.button(parent, name, text, kind)
    return W.makeActionButton(parent, name, text, 0, kind == "trust" and "Success" or "Danger")
end

function WidgetEventShapes.current()
    if C.MODE.Structure.Classic then
        return Classic
    end
    return Modern
end

return WidgetEventShapes
