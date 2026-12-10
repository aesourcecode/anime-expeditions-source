--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    PanelChrome  -  the shared frame of a panel outside Classic: the panel surface, its title bar and
    the row shapes small panels are made of. Loaded by Widgets.luau; adds to W:
      makePanel(parent, name, width)              padded panel that grows with its rows
      makeTitleBar(panel, title, order)           { header, title, close }, the panel's full width
      makeTitleFill(parent, name) -> bar          the bar alone; its title and controls go in a sibling
                                                  named Header, whose text Skin colours for the bar
      makeTitleHeader(parent) -> header           that Header, level with the rows, as tall as the bar
      makeNumberRow(parent, name, label, text, labelWidth, order)   label + right-aligned input
      makeSwitchRow(parent, name, label, order)                     label + switch at the right
      makeActionButton(parent, name, text, order, textRole)         full-width button
      makeTextButton(parent, name, text, order, textRole)           button as wide as its text
      makeButtonRow(parent, name, specs, order) -> buttons, row     equal buttons side by side
      makeTextField(parent, name, text, alignment) -> box, field    a bare input field
      makeSearchField(parent, name, placeholder) -> box, field      search-height field
      makeDivider(parent, order, air?) / makeGroupBreak(parent, order)   hairlines between row groups
      makeRowFrame(parent, name, order) / makeRowLabel(row, text, width) a bare row and its label
      makeMenu(parent, name, width) / makeMenuItem(menu, name, text, order)   a popup menu and its rows
      makeLoadingList(parent, name) -> list       scrolls; shows "Loading…" until its wiring fills it
    Classic builds its panels with its own code.
]]

local C = require(script.Parent.Constants)
local TypeScale = require(script.Parent.TypeScale)
local T = C.T
local LAYOUT = C.LAYOUT

return function(W)
    -- width: a number that stays, or a function that follows the layout (PanelSizes.of).
    function W.makePanel(parent, name, width)
        local panel = Instance.new("Frame")
        panel.Name = name
        panel.BackgroundColor3 = T.PanelBg
        panel.BackgroundTransparency = T.PanelAlpha
        panel.BorderSizePixel = 0
        W.lay(panel, "Size", function()
            return UDim2.new(0, W.measure(width), 0, 0)
        end)
        panel.AutomaticSize = Enum.AutomaticSize.Y
        panel.Active = true
        panel.Parent = parent
        W.addCorner(panel, "Big")
        W.addStroke(panel)
        W.addPadding(panel, "PanelPad", "PanelPad", "PanelPad", "PanelPad")
        W.addListLayout(panel, "RowGap")
        table.insert(W.getThemed().panels, panel)
        W.attachPanelBackground(panel)
        return panel
    end

    function W.makeTitleHeader(parent)
        local header = Instance.new("Frame")
        header.Name = "Header"
        header.BackgroundTransparency = 1
        W.layProps(header, function()
            return { Position = UDim2.new(0, 0, 0, -LAYOUT.PanelPad), Size = UDim2.new(1, 0, 0, LAYOUT.TitleBar) }
        end)
        header.Parent = parent
        return header
    end

    -- From the panel padding past the parent's padding to its edges, with a rule under
    -- it. Filled (TitleBarFill) it rounds its top and a SquareBottom squares its lower
    -- corners; plain it is clear. Custom's title bar layers replace both (Skin).
    function W.makeTitleFill(parent, name)
        local bar = Instance.new("Frame")
        bar.Name = name
        bar.BorderSizePixel = 0
        W.layProps(bar, function()
            local pad = LAYOUT.PanelPad
            return {
                Position = UDim2.new(0, -pad, 0, -pad),
                Size = UDim2.new(1, pad * 2, 0, LAYOUT.TitleBar),
                BackgroundTransparency = C.MODE.Structure.TitleBarFill and 0 or 1
            }
        end)
        bar.Parent = parent
        table.insert(W.getThemed().surfaces, { inst = bar, surface = "titleBar" })
        W.paint(bar, "BackgroundColor3", "Header")
        W.addCorner(bar, "Big")
        local squareBottom = Instance.new("Frame")
        squareBottom.Name = "SquareBottom"
        squareBottom.BorderSizePixel = 0
        squareBottom.Position = UDim2.new(0, 0, 0.5, 0)
        squareBottom.Size = UDim2.new(1, 0, 0.5, 0)
        W.paint(squareBottom, "BackgroundColor3", "Header")
        W.lay(squareBottom, "Visible", function()
            return C.MODE.Structure.TitleBarFill == true
        end)
        squareBottom.Parent = bar

        local rule = Instance.new("Frame")
        rule.Name = "Rule"
        rule.BorderSizePixel = 0
        rule.Position = UDim2.new(0, 0, 1, -1)
        rule.Size = UDim2.new(1, 0, 0, 1)
        W.paint(rule, "BackgroundColor3", "PanelStroke")
        rule.Parent = bar
        return bar
    end

    function W.makeTitleBar(panel, titleText, order)
        local item = Instance.new("Frame")
        item.Name = "TitleBar"
        item.BackgroundTransparency = 1
        -- The bar starts a panel padding above this item, so the next row lands a panel
        -- padding below it.
        W.lay(item, "Size", function()
            return UDim2.new(1, 0, 0, LAYOUT.TitleBar - LAYOUT.RowGap)
        end)
        item.LayoutOrder = order or 0
        item.Parent = panel
        W.makeTitleFill(item, "Bar")
        local header = W.makeTitleHeader(item)

        local title = Instance.new("TextLabel")
        title.Name = "Title"
        title.BackgroundTransparency = 1
        title.Text = titleText
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.TextTruncate = Enum.TextTruncate.AtEnd
        W.lay(title, "Size", function()
            return UDim2.new(1, -LAYOUT.IconSlot, 1, 0)
        end)
        TypeScale.style(title, "Title")
        W.paint(title, "TextColor3", "TextPrimary")
        title.Parent = header

        local close = Instance.new("TextButton")
        close.Name = "Close"
        close.BackgroundTransparency = 1
        close.Text = "\u{00D7}"
        W.layProps(close, function()
            return { Size = UDim2.new(0, LAYOUT.IconSlot, 1, 0), Position = UDim2.new(1, -LAYOUT.IconSlot, 0, 0) }
        end)
        close.ZIndex = 3
        TypeScale.style(close, "Glyph")
        W.paint(close, "TextColor3", "TextSecondary")
        close.Parent = header

        local dragHandle = Instance.new("TextButton")
        dragHandle.Name = "DragHandle"
        dragHandle.BackgroundTransparency = 1
        dragHandle.Text = ""
        W.lay(dragHandle, "Size", function()
            return UDim2.new(1, -LAYOUT.IconSlot, 1, 0)
        end)
        dragHandle.ZIndex = 2
        dragHandle.Parent = header

        return { header = header, title = title, close = close, dragHandle = dragHandle }
    end

    function W.makeRowLabel(row, labelText, labelWidth)
        local label = Instance.new("TextLabel")
        label.Name = "Label"
        label.BackgroundTransparency = 1
        label.Text = labelText
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.TextTruncate = Enum.TextTruncate.AtEnd
        W.lay(label, "Size", function()
            return UDim2.new(0, W.measure(labelWidth), 1, 0)
        end)
        TypeScale.style(label, "Label")
        W.paint(label, "TextColor3", "TextLabel")
        label.Parent = row
        return label
    end

    function W.makeRowFrame(parent, name, order)
        local row = Instance.new("Frame")
        row.Name = name
        row.BackgroundTransparency = 1
        W.lay(row, "Size", function()
            return UDim2.new(1, 0, 0, LAYOUT.Row)
        end)
        row.LayoutOrder = order or 0
        row.Parent = parent
        return row
    end

    function W.makeTextField(parent, name, text, alignment)
        local field = W.makeBlob(name .. "InputWrap", parent)
        W.lay(field, "Size", function()
            return UDim2.new(1, 0, 0, LAYOUT.Row)
        end)

        local box = Instance.new("TextBox")
        box.Name = name .. "Box"
        box.BackgroundTransparency = 1
        box.Text = text
        box.TextColor3 = T.BrightGold
        box.PlaceholderColor3 = T.DarkGold
        box.TextXAlignment = alignment or Enum.TextXAlignment.Left
        box.ClearTextOnFocus = false
        box.BorderSizePixel = 0
        W.layProps(box, function()
            return { Position = UDim2.new(0, LAYOUT.FieldPad, 0, 0), Size = UDim2.new(1, -LAYOUT.FieldPad * 2, 1, 0) }
        end)
        TypeScale.style(box, "Number")
        box.Parent = field
        W.wireFieldStates(field, box)
        return box, field
    end

    function W.makeSearchField(parent, name, placeholder)
        local box, field = W.makeTextField(parent, name, "")
        W.lay(field, "Size", function()
            return UDim2.new(1, 0, 0, LAYOUT.Search)
        end)
        box.PlaceholderText = placeholder
        TypeScale.style(box, "Value")
        return box, field
    end

    function W.makeNumberRow(parent, name, labelText, defaultText, labelWidth, order)
        local row = W.makeRowFrame(parent, name, order)
        W.makeRowLabel(row, labelText, labelWidth)

        local box, field = W.makeTextField(row, name, defaultText, Enum.TextXAlignment.Right)
        W.layProps(field, function()
            local offset = W.measure(labelWidth) + LAYOUT.LabelGap
            return { Position = UDim2.new(0, offset, 0, 0), Size = UDim2.new(1, -offset, 1, 0) }
        end)
        return box, row
    end

    -- Returns the toggle, the row and the label.
    function W.makeSwitchRow(parent, name, labelText, order)
        local row = W.makeRowFrame(parent, name .. "Row", order)
        local label = W.makeRowLabel(row, labelText, 0)
        W.lay(label, "Size", function()
            return UDim2.new(1, -(LAYOUT.ToggleWidth + LAYOUT.LabelGap), 1, 0)
        end)

        local toggle = W.makeToggle(name, row, true)
        toggle.AnchorPoint = Vector2.new(1, 0.5)
        toggle.Position = UDim2.new(1, 0, 0.5, 0)
        return toggle, row, label
    end

    function W.makeLoadingList(parent, name)
        local list = Instance.new("ScrollingFrame")
        list.Name = name
        list.BackgroundTransparency = 1
        list.BorderSizePixel = 0
        list.CanvasSize = UDim2.new(0, 0, 0, 0)
        list.AutomaticCanvasSize = Enum.AutomaticSize.Y
        list.ScrollBarThickness = 4
        list.ScrollBarImageColor3 = T.ScrollBar
        list.Parent = parent
        W.addListLayout(list, 4, Enum.FillDirection.Vertical)
        table.insert(W.getThemed().scrollbars, list)

        local placeholder = Instance.new("TextLabel")
        placeholder.Name = "Placeholder"
        placeholder.BackgroundTransparency = 1
        placeholder.Text = "Loading…"
        placeholder.TextWrapped = true
        W.lay(placeholder, "Size", function()
            return UDim2.new(1, 0, 0, LAYOUT.Row)
        end)
        TypeScale.style(placeholder, "Caption")
        W.paint(placeholder, "TextColor3", "TextSecondary")
        placeholder.Parent = list
        return list
    end

    -- Hidden until its opener shows it.
    function W.makeMenu(parent, name, width)
        local menu = Instance.new("Frame")
        menu.Name = name
        menu.BorderSizePixel = 0
        W.lay(menu, "Size", function()
            return UDim2.new(0, W.measure(width), 0, 0)
        end)
        menu.AutomaticSize = Enum.AutomaticSize.Y
        menu.Visible = false
        W.paint(menu, "BackgroundColor3", "Field")
        menu.Parent = parent
        W.addCorner(menu)
        W.addStroke(menu)
        W.addPadding(menu, 4, 4, 4, 4)
        W.addListLayout(menu, 2)
        return menu
    end

    -- Lit under the cursor; its text colour is the caller's (a menu greys out what cannot
    -- be used).
    function W.makeMenuItem(menu, name, text, order)
        local item = Instance.new("TextButton")
        item.Name = name
        item.Text = text
        item.TextXAlignment = Enum.TextXAlignment.Left
        item.TextTruncate = Enum.TextTruncate.AtEnd
        item.AutoButtonColor = false
        item.BorderSizePixel = 0
        item.BackgroundTransparency = 1
        W.lay(item, "Size", function()
            return UDim2.new(1, 0, 0, LAYOUT.Row - 4)
        end)
        item.LayoutOrder = order or 0
        TypeScale.style(item, "Label")
        item.TextColor3 = T.BrightGold
        W.paint(item, "BackgroundColor3", "FieldHover")
        item.Parent = menu
        W.addCorner(item)
        W.addPadding(item, 8, 8, 0, 0)
        item.MouseEnter:Connect(function()
            if W.pointerBlocked(item) then
                return
            end
            item.BackgroundTransparency = 0
        end)
        item.MouseLeave:Connect(function()
            item.BackgroundTransparency = 1
        end)
        return item
    end

    -- air (a function, laid with the layout) sets the room on each side.
    function W.makeDivider(parent, order, air)
        local divider = Instance.new("Frame")
        divider.Name = "Divider"
        divider.BackgroundTransparency = 1
        divider.Size = UDim2.new(1, 0, 0, 5)
        if air then
            W.lay(divider, "Size", function()
                return UDim2.new(1, 0, 0, air() * 2 + 1)
            end)
        end
        divider.LayoutOrder = order or 0
        divider.Parent = parent

        local line = Instance.new("Frame")
        line.Name = "Line"
        line.BorderSizePixel = 0
        line.Position = UDim2.new(0, 0, 0.5, 0)
        line.Size = UDim2.new(1, 0, 0, 1)
        W.paint(line, "BackgroundColor3", "Divider")
        line.Parent = divider
        return divider
    end

    function W.makeGroupBreak(parent, order)
        local divider = W.makeDivider(parent, order, function()
            return math.max(LAYOUT.PanelPad - LAYOUT.RowGap, 0)
        end)
        divider.Name = "Break"
        return divider
    end

    -- textRole (default TextPrimary) colours its text.
    function W.makeActionButton(parent, name, text, order, textRole)
        local button = Instance.new("TextButton")
        button.Name = name
        button.BackgroundColor3 = T.BlobBg
        button.BackgroundTransparency = T.BlobAlpha
        button.BorderSizePixel = 0
        button.AutoButtonColor = true
        button.Text = text
        W.lay(button, "Size", function()
            return UDim2.new(1, 0, 0, LAYOUT.Row)
        end)
        button.LayoutOrder = order or 0
        TypeScale.style(button, "Button")
        W.paint(button, "TextColor3", textRole or "TextPrimary")
        button.Parent = parent
        W.addCorner(button)
        W.addStroke(button)
        table.insert(W.getThemed().blobs, button)
        W.wireFieldStates(button)
        return button
    end

    function W.makeTextButton(parent, name, text, order, textRole)
        local button = W.makeActionButton(parent, name, text, order, textRole)
        button.AutomaticSize = Enum.AutomaticSize.X
        button.Size = UDim2.new(0, 0, 1, 0)
        W.addPadding(button, 10, 10, 0, 0)
        return button
    end

    -- specs = { { name, text, role? }, ... }; returns the buttons in that order, then the
    -- row.
    function W.makeButtonRow(parent, name, specs, order)
        local row = W.makeRowFrame(parent, name, order)
        W.addListLayout(row, "RowGap", Enum.FillDirection.Horizontal)

        local count = #specs
        local buttons = {}
        for index, spec in ipairs(specs) do
            local button = W.makeActionButton(row, spec.name, spec.text, index, spec.role)
            W.lay(button, "Size", function()
                return UDim2.new(1 / count, -LAYOUT.RowGap * (count - 1) / count, 1, 0)
            end)
            buttons[index] = button
        end
        return buttons, row
    end
end
