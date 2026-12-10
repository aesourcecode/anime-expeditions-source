--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    RenamePanel  -  the Rename popup (RenameTool wires it; Actions.RenameSelection opens it, key N):
    the pattern, the order, the numbering's Start / Step / Digits, a preview of the first names, the
    main tokens, and Cancel / Rename. One builder for every mode: the tool shell gives each mode its
    frame and the rows stack under it. The preview's rows always exist (blank when unused), so the
    popup fits itself to its rows in any mode and text size.
      RenamePanel.build(sg) -> refs: RenamePanel, RenamePattern, RenameStart, RenameStep, RenameDigits,
        RenamePreviewRows (labels, in order), RenameMore, RenameApply, RenameCancel,
        setRenameOrderChanged(fn(text)), RenameTitleCount(count)
    The order choices are RenameTool.ORDERS (RenameTool requires nothing).
]]

local C = require(script.Parent.Constants)
local W = require(script.Parent.Widgets)
local TypeScale = require(script.Parent.TypeScale)
local PanelSizes = require(script.Parent.PanelSizes)
local RenameTool = require(script.Parent.Parent.Parent.RenameTool)
local LAYOUT = C.LAYOUT

local RenamePanel = {}

local ORDERS = RenameTool.ORDERS
local PREVIEW_ROWS = 3
local TOKENS = "$ name    * number    {a} letter"

-- A label in the theme's colour for its role, at the mode's text size for `typeRole`.
local function label(parent, name, text, colorRole, typeRole, order)
    local made = Instance.new("TextLabel")
    made.Name = name
    made.BackgroundTransparency = 1
    made.Text = text
    made.TextXAlignment = Enum.TextXAlignment.Left
    made.TextTruncate = Enum.TextTruncate.AtEnd
    W.lay(made, "Size", function()
        return UDim2.new(1, 0, 0, LAYOUT.Row - 6)
    end)
    made.LayoutOrder = order or 0
    TypeScale.style(made, typeRole)
    W.paint(made, "TextColor3", colorRole)
    made.Parent = parent
    return made
end

-- One cell of the numbering row: a caption and a short field.
local function numberCell(row, name, caption, default, order)
    local cell = Instance.new("Frame")
    cell.Name = name .. "Cell"
    cell.BackgroundTransparency = 1
    W.lay(cell, "Size", function()
        return UDim2.new(1 / 3, -LAYOUT.RowGap * 2 / 3, 1, 0)
    end)
    cell.LayoutOrder = order
    cell.Parent = row
    local captionLabel = W.makeRowLabel(cell, caption, 0)
    captionLabel.Size = UDim2.new(0.5, 0, 1, 0)
    TypeScale.style(captionLabel, "Caption")
    local box, field = W.makeTextField(cell, name, default, Enum.TextXAlignment.Center)
    field.Position = UDim2.new(0.5, 0, 0, 0)
    field.Size = UDim2.new(0.5, 0, 1, 0)
    return box
end

function RenamePanel.build(sg)
    -- The height fit() gave the panel from its rows: what a relayout keeps, until fit
    -- runs again.
    local fittedHeight = nil
    local panel, chrome = W.makeToolShell(sg, "Rename", PanelSizes.of("Rename"), function()
        return fittedHeight or PanelSizes.get().RenameHeight
    end)
    local refs = { RenamePanel = panel }

    local content = Instance.new("Frame")
    content.Name = "RenameContent"
    content.BackgroundTransparency = 1
    content.Position = UDim2.new(0, 0, 0, chrome.bodyTop)
    content.Size = UDim2.new(1, 0, 1, -chrome.bodyTop)
    content.Parent = chrome.body
    W.addListLayout(content, "RowGap")

    refs.RenamePattern = W.makeTextField(content, "RenamePattern", "")
    refs.RenamePattern.PlaceholderText = "Shockwave_{n}"
    refs.RenamePattern.Parent.LayoutOrder = 1

    local orderRow = W.makeRowFrame(content, "RenameOrderRow", 2)
    local _, orderWrap, onOrderChanged = W.makeDropdown("RenameOrder", orderRow, ORDERS, ORDERS[1])
    orderWrap.Position = UDim2.new(0, 0, 0, 0)
    orderWrap.Size = UDim2.new(1, 0, 1, 0)
    refs.setRenameOrderChanged = onOrderChanged

    local numbers = W.makeRowFrame(content, "RenameNumbers", 3)
    W.addListLayout(numbers, "RowGap", Enum.FillDirection.Horizontal)
    refs.RenameStart = numberCell(numbers, "RenameStart", "Start", "1", 1)
    refs.RenameStep = numberCell(numbers, "RenameStep", "Step", "1", 2)
    refs.RenameDigits = numberCell(numbers, "RenameDigits", "Digits", "1", 3)

    local preview = Instance.new("Frame")
    preview.Name = "RenamePreview"
    preview.BackgroundTransparency = 1
    preview.Size = UDim2.new(1, 0, 0, 0)
    preview.AutomaticSize = Enum.AutomaticSize.Y
    preview.LayoutOrder = 5
    preview.Parent = content
    W.addListLayout(preview, 0)
    refs.RenamePreviewRows = {}
    for index = 1, PREVIEW_ROWS do
        refs.RenamePreviewRows[index] = label(preview, "Preview" .. index, "", "TextPrimary", "Value", index)
    end
    refs.RenameMore = label(preview, "More", "", "TextLabel", "Caption", PREVIEW_ROWS + 1)

    label(content, "Tokens", TOKENS, "TextLabel", "Caption", 6)

    local buttons = W.makeButtonRow(content, "RenameButtons", {
        { name = "RenameCancel", text = "Cancel" },
        { name = "RenameApply", text = "Rename", role = "Success" }
    }, 7)
    refs.RenameCancel, refs.RenameApply = buttons[1], buttons[2]

    function refs.RenameTitleCount(count)
        chrome.title.Text = count == 1 and "Rename 1 item" or string.format("Rename %d items", count)
    end

    -- What the panel has beyond its rows (title bar, padding) plus the rows: its height.
    local layout = content:FindFirstChildOfClass("UIListLayout")
    local function fit()
        local scale = panel.AbsoluteSize.Y / math.max(panel.Size.Y.Offset, 1)
        if scale <= 0 then
            return
        end
        local around = panel.Size.Y.Offset - content.AbsoluteSize.Y / scale
        local wanted = math.ceil(around + layout.AbsoluteContentSize.Y / scale)
        if math.abs(wanted - panel.Size.Y.Offset) > 1 then
            fittedHeight = wanted
            panel.Size = UDim2.new(panel.Size.X.Scale, panel.Size.X.Offset, 0, wanted)
            -- The fit is the panel's own: its width still follows the layout.
            W.layHold(panel, "Size")
        end
    end
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
    task.defer(fit)
    return refs
end

return RenamePanel
