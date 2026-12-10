--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ColorPicker/Controls  -  the pieces under a colour wheel that the colour picker (ViewWheel) and the
    colour over life editor (ViewStops) share. Built from the plugin's panel pieces, so a theme dresses
    them and the layout (Relayout) moves them.
      Controls.wasNow(parent, order, onRevert) -> piece: the colour opened with (a press reverts)
        beside the colour now; piece:set(was, now)
      Controls.hex(parent, order, onCommit, stacked) -> piece: the hex and Copy (a plugin cannot write
        the clipboard, so Copy selects it); onCommit(color) on Enter or leaving; piece:set(color)
      Controls.channels(parent, order, onCommit) -> piece: R G B fields that are sliders (a drag moves
        the value, Shift a quarter as fast; a click types); piece:set(color), piece.slideTo(index, share)
      Controls.swatches(parent, order, label, onPick, options) -> piece: a row of colour chips;
        options.onAdd() adds a "+" chip, options.onRemove(color) on a right press; piece:set(colors, current)
      Controls.liveLine(parent, order) -> piece: "Meshes › Color, live on 3 selected"; piece:set(title, options)
      Controls.footer(parent, order, onCancel, onApply) -> { frame, status, cancel, apply }
      Controls.note(parent, order, text) -> label: small wrapped secondary text
      Controls.place(panel, screenGui, anchor): beside the opening row (left, else right), else centred
        near the top; always inside the screen
      Controls.watchPlaced(panel, handle, onPlaced): onPlaced() once a drag of `handle` moves the panel
    User colours carry `_noColorRemap`: the theme's recolouring never touches them.
]]

local UserInputService = game:GetService("UserInputService")
local UIBuilder = script.Parent.Parent.UIBuilder
local C = require(UIBuilder.Constants)
local W = require(UIBuilder.Widgets)
local TypeScale = require(UIBuilder.TypeScale)
local PanelSizes = require(UIBuilder.PanelSizes)
local ColorMath = require(UIBuilder.ThemeModes.ColorMath)
local LAYOUT = C.LAYOUT

local Controls = {}

-- How tall the was / now pair stands beyond a row.
local PAIR_EXTRA = 4
-- How much smaller than a row a colour chip is.
local CHIP_INSET = 11
local LETTER = 14
local BAR = 3
local SCRUB_FINE = 0.25
-- How far a press moves before it slides instead of typing, in screen pixels.
local DRAG_START = 3

local function userColor(frame)
    frame:SetAttribute("_noColorRemap", true)
    return frame
end

-- Black or white, whichever reads on `color`.
local function inkFor(color)
    local light = color.R * 0.299 + color.G * 0.587 + color.B * 0.114
    return light > 0.55 and Color3.new(0, 0, 0) or Color3.new(1, 1, 1)
end

local function byteOf(value)
    return math.floor(value * 255 + 0.5)
end

function Controls.wasNow(parent, order, onRevert)
    local pair = Instance.new("Frame")
    pair.Name = "WasNow"
    pair.BackgroundTransparency = 1
    pair.ClipsDescendants = true
    pair.LayoutOrder = order
    W.lay(pair, "Size", function()
        return UDim2.new(1, 0, 0, LAYOUT.Row + PAIR_EXTRA)
    end)
    pair.Parent = parent
    W.addCorner(pair)

    local was = userColor(Instance.new("TextButton"))
    was.Name = "Was"
    was.AutoButtonColor = false
    was.BorderSizePixel = 0
    was.Text = "Was"
    was.TextXAlignment = Enum.TextXAlignment.Left
    was.TextYAlignment = Enum.TextYAlignment.Top
    was.Size = UDim2.fromScale(0.34, 1)
    TypeScale.style(was, "Caption")
    was.Parent = pair
    W.addPadding(was, 7, 4, 4, 4)
    was.Activated:Connect(onRevert)

    local now = userColor(Instance.new("Frame"))
    now.Name = "Now"
    now.BorderSizePixel = 0
    now.Position = UDim2.fromScale(0.34, 0)
    now.Size = UDim2.fromScale(0.66, 1)
    now.Parent = pair

    local piece = { frame = pair }
    function piece:set(wasColor, nowColor)
        was.BackgroundColor3 = wasColor
        was.TextColor3 = inkFor(wasColor)
        now.BackgroundColor3 = nowColor
    end
    return piece
end

function Controls.hex(parent, order, onCommit, stacked)
    local row = W.makeRowFrame(parent, "HexRow", order)
    local copy
    if stacked then
        W.lay(row, "Size", function()
            return UDim2.new(1, 0, 0, LAYOUT.Row * 2 + LAYOUT.RowGap)
        end)
        W.addListLayout(row, "RowGap")
        W.makeTextField(row, "Hex", "", Enum.TextXAlignment.Left)
        copy = W.makeActionButton(row, "Copy", "Copy", 2, "TextSecondary")
    else
        local list = W.addListLayout(row, "RowGap", Enum.FillDirection.Horizontal)
        list.VerticalAlignment = Enum.VerticalAlignment.Center
        local _, field = W.makeTextField(row, "Hex", "", Enum.TextXAlignment.Left)
        field.LayoutOrder = 1
        local fill = Instance.new("UIFlexItem")
        fill.FlexMode = Enum.UIFlexMode.Fill
        fill.Parent = field
        copy = W.makeTextButton(row, "Copy", "Copy", 2, "TextSecondary")
    end
    local box = row:FindFirstChildWhichIsA("TextBox", true)
    copy.Activated:Connect(function()
        box:CaptureFocus()
        box.SelectionStart = 1
        box.CursorPosition = #box.Text + 1
    end)
    local shown = ""
    box.FocusLost:Connect(function()
        local color = ColorMath.fromHex((string.gsub(box.Text, "%s", "")))
        if color then
            onCommit(color)
        else
            box.Text = shown
        end
    end)

    local piece = { box = box }
    function piece:set(color)
        shown = ColorMath.toHex(color)
        if not box:IsFocused() then
            box.Text = shown
        end
    end
    return piece
end

function Controls.channels(parent, order, onCommit)
    local row = W.makeRowFrame(parent, "Channels", order)
    W.addListLayout(row, "RowGap", Enum.FillDirection.Horizontal)
    local current = Color3.new(1, 1, 1)
    local cells = {}

    local function withChannel(color, index, value)
        local channels = { color.R, color.G, color.B }
        channels[index] = math.clamp(value, 0, 255) / 255
        return Color3.new(channels[1], channels[2], channels[3])
    end

    for index, letterText in ipairs({ "R", "G", "B" }) do
        local box, field = W.makeTextField(row, letterText, "0", Enum.TextXAlignment.Right)
        field.LayoutOrder = index
        W.lay(field, "Size", function()
            return UDim2.new(1 / 3, -LAYOUT.RowGap * 2 / 3, 1, 0)
        end)
        W.layProps(box, function()
            return {
                Position = UDim2.new(0, LAYOUT.FieldPad + LETTER, 0, 0),
                Size = UDim2.new(1, -(LAYOUT.FieldPad * 2 + LETTER), 1, -BAR)
            }
        end)

        local letter = Instance.new("TextLabel")
        letter.Name = "Letter"
        letter.BackgroundTransparency = 1
        letter.Text = letterText
        W.layProps(letter, function()
            return { Position = UDim2.new(0, LAYOUT.FieldPad - 4, 0, 0), Size = UDim2.new(0, LETTER + 4, 1, -BAR) }
        end)
        TypeScale.style(letter, "Caption")
        W.paint(letter, "TextColor3", "TextSecondary")
        letter.Parent = field

        local bar = userColor(Instance.new("Frame"))
        bar.Name = "Range"
        bar.BackgroundColor3 = Color3.new(1, 1, 1)
        bar.BorderSizePixel = 0
        bar.AnchorPoint = Vector2.new(0, 1)
        W.layProps(bar, function()
            return { Position = UDim2.new(0, LAYOUT.Corner, 1, 0), Size = UDim2.new(1, -LAYOUT.Corner * 2, 0, BAR) }
        end)
        bar.Parent = field
        local ramp = Instance.new("UIGradient")
        ramp.Parent = bar
        local tick = userColor(Instance.new("Frame"))
        tick.Name = "Tick"
        tick.BackgroundColor3 = Color3.new(1, 1, 1)
        tick.BorderSizePixel = 0
        tick.AnchorPoint = Vector2.new(0.5, 1)
        tick.Size = UDim2.fromOffset(3, BAR + 4)
        tick.Parent = bar
        local edge = Instance.new("UIStroke")
        edge.Color = Color3.new(0, 0, 0)
        edge.Transparency = 0.4
        edge.Parent = tick

        box.FocusLost:Connect(function()
            local value = tonumber(box.Text)
            if value then
                onCommit(withChannel(current, index, value))
            else
                box.Text = tostring(byteOf(({ current.R, current.G, current.B })[index]))
            end
        end)

        -- A catcher over the field takes the press: a drag slides the value (Shift: a
        -- quarter of the travel); a release without a drag types into the box, and the
        -- catcher steps aside meanwhile.
        local catcher = Instance.new("TextButton")
        catcher.Name = "Slide"
        catcher.BackgroundTransparency = 1
        catcher.Text = ""
        catcher.AutoButtonColor = false
        catcher.Size = UDim2.fromScale(1, 1)
        catcher.ZIndex = box.ZIndex + 2
        catcher.Parent = field
        box.Focused:Connect(function()
            catcher.Visible = false
        end)
        box.FocusLost:Connect(function()
            catcher.Visible = true
        end)

        local pressedAt = nil
        local sliding = false
        local last = nil
        catcher.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                pressedAt = input.Position.X
                last = input.Position.X
                sliding = false
            end
        end)
        table.insert(
            W.getUISConnections(),
            UserInputService.InputChanged:Connect(function(input)
                if not pressedAt or input.UserInputType ~= Enum.UserInputType.MouseMovement then
                    return
                end
                if not sliding and math.abs(input.Position.X - pressedAt) < DRAG_START then
                    return
                end
                sliding = true
                local fine = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
                    or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
                local width = math.max(bar.AbsoluteSize.X, 1)
                local share
                if fine then
                    share = ({ current.R, current.G, current.B })[index]
                        + (input.Position.X - last) * SCRUB_FINE / width
                else
                    share = (input.Position.X - bar.AbsolutePosition.X) / width
                end
                last = input.Position.X
                onCommit(withChannel(current, index, math.clamp(share, 0, 1) * 255))
            end)
        )
        table.insert(
            W.getUISConnections(),
            UserInputService.InputEnded:Connect(function(input)
                if input.UserInputType ~= Enum.UserInputType.MouseButton1 or not pressedAt then
                    return
                end
                local typed = not sliding
                pressedAt = nil
                sliding = false
                if typed then
                    box:CaptureFocus()
                    box.SelectionStart = 1
                    box.CursorPosition = #box.Text + 1
                end
            end)
        )
        cells[index] = { box = box, ramp = ramp, tick = tick }
    end

    local piece = { frame = row }
    function piece.slideTo(index, share)
        onCommit(withChannel(current, index, math.clamp(share, 0, 1) * 255))
    end
    function piece:set(color)
        current = color
        local channels = { color.R, color.G, color.B }
        for index, cell in ipairs(cells) do
            if not cell.box:IsFocused() then
                cell.box.Text = tostring(byteOf(channels[index]))
            end
            cell.ramp.Color = ColorSequence.new(withChannel(color, index, 0), withChannel(color, index, 255))
            cell.tick.Position = UDim2.fromScale(channels[index], 1)
        end
    end
    return piece
end

function Controls.swatches(parent, order, labelText, onPick, options)
    options = options or {}
    local row = W.makeRowFrame(parent, labelText:gsub("%s+", "") .. "Colors", order)
    -- Caption-sized, as the colour rows are a compact list beside their chips.
    TypeScale.style(W.makeRowLabel(row, labelText, PanelSizes.of("ColorLabel")), "Caption")
    local holder = Instance.new("Frame")
    holder.Name = "Chips"
    holder.BackgroundTransparency = 1
    W.layProps(holder, function()
        local left = PanelSizes.get().ColorLabel + LAYOUT.LabelGap
        return { Position = UDim2.new(0, left, 0, 0), Size = UDim2.new(1, -left, 1, 0) }
    end)
    holder.ClipsDescendants = true
    holder.Parent = row
    local list = W.addListLayout(holder, 5, Enum.FillDirection.Horizontal)
    list.VerticalAlignment = Enum.VerticalAlignment.Center

    local function chipSize()
        return UDim2.fromOffset(LAYOUT.Row - CHIP_INSET, LAYOUT.Row - CHIP_INSET)
    end
    local add = nil
    if options.onAdd then
        add = Instance.new("TextButton")
        add.Name = "Add"
        add.BackgroundTransparency = 1
        add.Text = "+"
        add.LayoutOrder = 1000
        W.lay(add, "Size", chipSize)
        TypeScale.style(add, "Glyph")
        W.paint(add, "TextColor3", "TextSecondary")
        add.Parent = holder
        W.addCorner(add)
        W.addStroke(add)
        add.Activated:Connect(options.onAdd)
    end

    local chips = {}
    local shown = nil
    local function makeChip(color, index)
        local chip = userColor(Instance.new("TextButton"))
        chip.Name = "Chip"
        chip.Text = ""
        chip.AutoButtonColor = false
        chip.BorderSizePixel = 0
        chip.BackgroundColor3 = color
        chip.LayoutOrder = index
        W.lay(chip, "Size", chipSize)
        chip.Parent = holder
        W.addCorner(chip)
        Instance.new("UIStroke").Parent = chip
        chip.Activated:Connect(function()
            onPick(color)
        end)
        if options.onRemove then
            chip.MouseButton2Click:Connect(function()
                options.onRemove(color)
            end)
        end
        return chip
    end
    local piece = { frame = row }
    -- The chips are made again only when the colours change; a drag moves only the ring.
    function piece:set(colors, current)
        local hexes = {}
        for index, color in ipairs(colors) do
            hexes[index] = ColorMath.toHex(color)
        end
        local key = table.concat(hexes, " ")
        if key ~= shown then
            shown = key
            for _, chip in ipairs(chips) do
                chip:Destroy()
            end
            chips = {}
            for index, color in ipairs(colors) do
                chips[index] = makeChip(color, index)
            end
        end
        local currentHex = current and ColorMath.toHex(current)
        for index, chip in ipairs(chips) do
            local ring = chip:FindFirstChildOfClass("UIStroke")
            local isCurrent = hexes[index] == currentHex
            ring.Thickness = isCurrent and 2 or 1
            ring.Color = isCurrent and Color3.new(1, 1, 1) or Color3.new(0, 0, 0)
            ring.Transparency = isCurrent and 0 or 0.6
        end
        row.Visible = #colors > 0 or add ~= nil
    end
    return piece
end

-- The type section a row sits in ("Meshes"): the outermost section frame around it
-- (WidgetSections names each "<name>Section", its header Header.Title). A panel's own
-- title bar is not one.
local function sectionTitleOf(row)
    local title = nil
    local node = row
    while node do
        local header = string.sub(node.Name, -7) == "Section" and node:FindFirstChild("Header")
        local label = header and header:FindFirstChild("Title")
        if label and label:IsA("TextLabel") then
            title = label.Text
        end
        node = node.Parent
    end
    return title
end

function Controls.liveLine(parent, order)
    local live = W.makeRowFrame(parent, "Live", order)
    W.lay(live, "Size", function()
        return UDim2.new(1, 0, 0, LAYOUT.Text + 6)
    end)
    local dot = Instance.new("Frame")
    dot.Name = "Dot"
    dot.BorderSizePixel = 0
    dot.AnchorPoint = Vector2.new(0, 0.5)
    dot.Position = UDim2.new(0, 0, 0.5, 0)
    dot.Size = UDim2.fromOffset(7, 7)
    W.paint(dot, "BackgroundColor3", "Success")
    dot.Parent = live
    W.addCorner(dot, UDim.new(0.5, 0))
    local text = Instance.new("TextLabel")
    text.Name = "Text"
    text.BackgroundTransparency = 1
    text.TextXAlignment = Enum.TextXAlignment.Left
    text.TextTruncate = Enum.TextTruncate.AtEnd
    text.Position = UDim2.new(0, 14, 0, 0)
    text.Size = UDim2.new(1, -14, 1, 0)
    TypeScale.style(text, "Caption")
    W.paint(text, "TextColor3", "TextLabel")
    text.Parent = live

    local piece = { frame = live }
    function piece:set(title, options)
        local section = options.anchor and sectionTitleOf(options.anchor)
        local where = section and (section .. " › " .. title) or title
        live.Visible = options.live ~= nil and options.live > 0
        if live.Visible then
            text.Text = string.format("%s, live on %d selected", where, options.live)
        end
    end
    return piece
end

function Controls.footer(parent, order, onCancel, onApply)
    local row = W.makeRowFrame(parent, "Footer", order)
    W.addListLayout(row, "RowGap", Enum.FillDirection.Horizontal).VerticalAlignment = Enum.VerticalAlignment.Center
    local status = Instance.new("TextLabel")
    status.Name = "Status"
    status.BackgroundTransparency = 1
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.TextTruncate = Enum.TextTruncate.AtEnd
    status.Size = UDim2.fromScale(0, 1)
    status.LayoutOrder = 1
    TypeScale.style(status, "Caption")
    W.paint(status, "TextColor3", "TextSecondary")
    status.Parent = row
    local fill = Instance.new("UIFlexItem")
    fill.FlexMode = Enum.UIFlexMode.Fill
    fill.Parent = status
    local cancel = W.makeTextButton(row, "Cancel", "Cancel", 2, "TextSecondary")
    local apply = W.makeTextButton(row, "Apply", "Apply", 3, "Success")
    cancel.Activated:Connect(onCancel)
    apply.Activated:Connect(onApply)
    return { frame = row, status = status, cancel = cancel, apply = apply }
end

function Controls.note(parent, order, text)
    local note = Instance.new("TextLabel")
    note.Name = "Note"
    note.BackgroundTransparency = 1
    note.Text = text
    note.TextXAlignment = Enum.TextXAlignment.Left
    note.TextWrapped = true
    note.AutomaticSize = Enum.AutomaticSize.Y
    note.LayoutOrder = order
    W.lay(note, "Size", function()
        return UDim2.new(1, 0, 0, LAYOUT.Text + 4)
    end)
    TypeScale.style(note, "Caption")
    W.paint(note, "TextColor3", "TextSecondary")
    note.Parent = parent
    return note
end

-- Between a panel and the row that opened it.
local BESIDE = 8

function Controls.place(panel, screenGui, anchor)
    local scale = W._getScale(panel)
    local screen = screenGui.AbsoluteSize / scale
    local size = panel.AbsoluteSize / scale
    local x, y
    if anchor and anchor.Parent then
        local at = anchor.AbsolutePosition / scale
        x = at.X - size.X - BESIDE
        if x < 4 then
            x = at.X + anchor.AbsoluteSize.X / scale + BESIDE
        end
        y = at.Y
    else
        x = (screen.X - size.X) / 2
        y = screen.Y * 0.25
    end
    x = math.clamp(x, 4, math.max(screen.X - size.X - 4, 4))
    y = math.clamp(y, 4, math.max(screen.Y - size.Y - 4, 4))
    panel.Position = UDim2.fromOffset(x, y)
end

function Controls.watchPlaced(panel, handle, onPlaced)
    local pressed = false
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            pressed = true
        end
    end)
    table.insert(
        W.getUISConnections(),
        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                pressed = false
            end
        end)
    )
    panel:GetPropertyChangedSignal("Position"):Connect(function()
        if pressed then
            onPlaced()
        end
    end)
end

return Controls
