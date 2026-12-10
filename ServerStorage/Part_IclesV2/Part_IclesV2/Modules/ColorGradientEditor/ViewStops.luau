--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ColorGradientEditor/ViewStops  -  the colour over life editor outside Classic: the sequence as a
    strip with a pin under it per stop, the selected stop's place, the colour wheel and the numbers
    for its colour, the effect's colours, the tools (Reverse, Even spacing, Smooth hues) and a footer
    (count, Cancel, Apply). A Stops | Presets switch shows the Presets page (Presets.luau) instead;
    the menu holds Copy, Paste, Code and Reset to the start, and Code shows the sequence as code.
      ViewStops.build(editor) -> view, or nil where the wheel cannot be drawn (the editor then builds
      its Classic body). The editor holds the stops (_stops, sorted by time, first at 0, last at 1)
      and the selection (_selectedIndex); the view draws them and calls the editor's methods.
        view.panel
        view.open(title, options, position)  options as ColorGradientEditor:Open takes them
        view.render(from)    every piece for the stops; `from` ("wheel") is not set again
        view.showPage(name)  "stops", "presets" or "code"
        view.close()         shuts the menu
        view.destroy()
        view.presets         the Presets page (its pick(kind, index) is what a tile press does)
    Pins: a press selects and drags one (the end stops stay put); let go below the rail, it is
    removed. A press on the rail away from the pins adds a stop there, on the strip selects the
    nearest. Crowded pins drop to a second tier. Delete or Backspace over the panel removes the
    selected stop.
]]

local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Modules = script.Parent.Parent
local UIBuilder = Modules.UIBuilder
local W = require(UIBuilder.Widgets)
local C = require(UIBuilder.Constants)
local PanelSizes = require(UIBuilder.PanelSizes)
local TypeScale = require(UIBuilder.TypeScale)
-- The colour picker's shared pieces, through its module: a release ships it as one
-- module.
local ColorPicker = require(Modules.ColorPicker)
local Wheel = ColorPicker.Wheel
local Controls = ColorPicker.Controls
local EffectColors = ColorPicker.EffectColors
local SequenceClipboard = require(Modules.SequenceClipboard)
local Presets = require(script.Parent.Presets)
local LAYOUT = C.LAYOUT

local ViewStops = {}

local PIN_WIDTH = 16
local PIN_HEIGHT = 20
local PICKED_WIDTH = 18
local PICKED_HEIGHT = 24
-- The stem from the strip down to a pin, and how far a second-tier pin hangs below the
-- first.
local STEM = 6
local TIER_DROP = 13
-- How far below the rail a dragged pin is let go to remove it.
local OFF_RAIL = 14
-- The strip and the rail stand in by half a pin, so an end stop's pin stays inside the
-- panel.
local INSET = PICKED_WIDTH / 2
-- Pins closer than this in pixels stand on two tiers.
local CROWDED = PIN_WIDTH + 2
local RAIL_HEIGHT = STEM + PICKED_HEIGHT + 4
-- The Stops | Presets switch: its text is caption-sized in every layout.
local SWITCH_WIDTH = 108
-- The wheel's share of the pick row.
local WHEEL_SHARE = 0.4
-- The narrowest a resize by hand may make the panel.
local MIN_WIDTH = 260
-- A pin grows or shrinks into its size as the selection moves to it or away (the press
-- answered).
local GROW = TweenInfo.new(0.14, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

-- A stop's pin: a marker in its colour with a stem up to the strip; an end stop carries
-- two grip lines (it stays at its end).
local function makePin(area)
    local pin = Wheel.makeMarker(area, PIN_WIDTH, PIN_HEIGHT, false)
    pin.Name = "Pin"
    pin.AnchorPoint = Vector2.new(0.5, 0)
    local stem = Instance.new("Frame")
    stem.Name = "Stem"
    stem.BackgroundColor3 = Color3.new(1, 1, 1)
    stem.BackgroundTransparency = 0.3
    stem.BorderSizePixel = 0
    stem.AnchorPoint = Vector2.new(0.5, 1)
    stem.Position = UDim2.new(0.5, 0, 0, -2)
    stem:SetAttribute("_noColorRemap", true)
    stem.Parent = pin
    local grip = Instance.new("Frame")
    grip.Name = "Grip"
    grip.BackgroundTransparency = 1
    grip.AnchorPoint = Vector2.new(0.5, 1)
    grip.Position = UDim2.new(0.5, 0, 1, -3)
    grip.Size = UDim2.fromOffset(6, 5)
    grip.ZIndex = 5
    grip.Parent = pin
    for index = 0, 1 do
        local line = Instance.new("Frame")
        line.BackgroundColor3 = Color3.new(0, 0, 0)
        line.BackgroundTransparency = 0.45
        line.BorderSizePixel = 0
        line.Position = UDim2.fromOffset(0, index * 3)
        line.Size = UDim2.new(1, 0, 0, 2)
        line.ZIndex = 5
        line:SetAttribute("_noColorRemap", true)
        line.Parent = grip
    end
    return pin
end

-- A press, drag or hover catcher over a piece, drawing nothing.
local function makeCatcher(parent, name)
    local catcher = Instance.new("TextButton")
    catcher.Name = name
    catcher.BackgroundTransparency = 1
    catcher.Text = ""
    catcher.AutoButtonColor = false
    catcher.Size = UDim2.fromScale(1, 1)
    catcher.ZIndex = 6
    catcher.Parent = parent
    return catcher
end

-- A frame as wide as its parent less INSET at both ends.
local function makeInset(parent, name)
    local frame = Instance.new("Frame")
    frame.Name = name
    frame.BorderSizePixel = 0
    frame.Position = UDim2.new(0, INSET, 0, 0)
    frame.Size = UDim2.new(1, -INSET * 2, 1, 0)
    frame.Parent = parent
    return frame
end

local function makeFill(parent)
    local fill = Instance.new("UIFlexItem")
    fill.FlexMode = Enum.UIFlexMode.Fill
    fill.Parent = parent
end

-- A text label as wide as its text, as tall as its row.
local function makeFitLabel(parent, name, role, color, order)
    local label = Instance.new("TextLabel")
    label.Name = name
    label.BackgroundTransparency = 1
    label.AutomaticSize = Enum.AutomaticSize.X
    label.Size = UDim2.fromScale(0, 1)
    label.LayoutOrder = order
    TypeScale.style(label, role)
    W.paint(label, "TextColor3", color)
    label.Parent = parent
    return label
end

-- The title bar: the Stops | Presets switch and the menu's button left of close.
local function buildTitleBar(parts)
    local bar = W.makeTitleBar(parts.panel, "Color over life", 0)
    W.makeDraggable(parts.panel, bar.dragHandle)
    -- Resized by its sides, as other panels are; the wheel scales with it
    -- (PanelPersistence keeps it).
    W.makeResizable(parts.panel, MIN_WIDTH, 0, { widthOnly = true })
    local function leftOfControls()
        return UDim2.new(1, -(LAYOUT.IconSlot * 2 + SWITCH_WIDTH + 8), 1, 0)
    end
    W.lay(bar.title, "Size", leftOfControls)
    W.lay(bar.dragHandle, "Size", leftOfControls)
    local switch = W.makeSegmentStrip(bar.header, "Pages")
    switch.AnchorPoint = Vector2.new(1, 0.5)
    switch.ZIndex = 3
    W.layProps(switch, function()
        return {
            Position = UDim2.new(1, -(LAYOUT.IconSlot * 2 + 4), 0.5, 0),
            Size = UDim2.new(0, SWITCH_WIDTH, 0, LAYOUT.Row - 6)
        }
    end)
    -- A quiet switch, as the graph editor's Curve | Presets: the lit page is a faint
    -- tint.
    parts.stopsTab = W.makeSegment(switch, "Stops", "Stops", 1, { fill = true, soft = true })
    parts.presetsTab = W.makeSegment(switch, "Presets", "Presets", 2, { fill = true, soft = true })
    TypeScale.style(parts.stopsTab, "Caption")
    TypeScale.style(parts.presetsTab, "Caption")
    local more = Instance.new("TextButton")
    more.Name = "More"
    more.BackgroundTransparency = 1
    more.Text = "\u{22EF}"
    W.layProps(more, function()
        return { Size = UDim2.new(0, LAYOUT.IconSlot, 1, 0), Position = UDim2.new(1, -LAYOUT.IconSlot * 2, 0, 0) }
    end)
    more.ZIndex = 3
    TypeScale.style(more, "Glyph")
    W.paint(more, "TextColor3", "TextSecondary")
    more.Parent = bar.header
    parts.bar = bar
    parts.more = more
end

-- The sequence, with a line at the selected stop's time.
local function buildStrip(parts)
    local row = W.makeRowFrame(parts.panel, "Strip", 2)
    W.lay(row, "Size", function()
        return UDim2.new(1, 0, 0, LAYOUT.Row + 6)
    end)
    local strip = makeInset(row, "Sequence")
    strip.BackgroundColor3 = Color3.new(1, 1, 1)
    strip:SetAttribute("_noColorRemap", true)
    W.addCorner(strip)
    local ramp = Instance.new("UIGradient")
    ramp.Parent = strip
    local timeLine = Instance.new("Frame")
    timeLine.Name = "At"
    timeLine.BackgroundColor3 = Color3.new(1, 1, 1)
    timeLine.BorderSizePixel = 0
    timeLine.AnchorPoint = Vector2.new(0.5, 0)
    timeLine.Size = UDim2.new(0, 2, 1, 6)
    timeLine.ZIndex = 3
    timeLine:SetAttribute("_noColorRemap", true)
    timeLine.Parent = strip
    local edge = Instance.new("UIStroke")
    edge.Color = Color3.new(0, 0, 0)
    edge.Transparency = 0.5
    edge.Parent = timeLine
    parts.stripRow = row
    parts.ramp = ramp
    parts.timeLine = timeLine
    parts.stripCatcher = makeCatcher(strip, "StripInput")
end

-- The pins' rail: the ring on the selected pin and the "+" that shows where a press adds
-- one.
local function buildRail(parts)
    local rail = Instance.new("Frame")
    rail.Name = "Rail"
    rail.BackgroundTransparency = 1
    rail.Size = UDim2.new(1, 0, 0, RAIL_HEIGHT)
    rail.LayoutOrder = 3
    rail.Parent = parts.panel
    local area = makeInset(rail, "Pins")
    area.BackgroundTransparency = 1
    local ring = Instance.new("Frame")
    ring.Name = "Picked"
    ring.BackgroundTransparency = 1
    ring.AnchorPoint = Vector2.new(0.5, 0)
    ring.Size = UDim2.fromOffset(PICKED_WIDTH + 6, PICKED_HEIGHT + 6)
    ring.ZIndex = 5
    ring.Parent = area
    W.addCorner(ring, UDim.new(0, 8))
    local ringStroke = Instance.new("UIStroke")
    ringStroke.Thickness = 2
    W.paint(ringStroke, "Color", "Accent")
    ringStroke.Parent = ring
    local ghost = Instance.new("TextLabel")
    ghost.Name = "Add"
    ghost.BackgroundTransparency = 1
    ghost.Text = "+"
    ghost.AnchorPoint = Vector2.new(0.5, 0)
    ghost.Size = UDim2.fromOffset(PIN_WIDTH, PIN_HEIGHT)
    ghost.Visible = false
    ghost.ZIndex = 4
    TypeScale.style(ghost, "Caption")
    W.paint(ghost, "TextColor3", "TextSecondary")
    ghost.Parent = area
    W.addCorner(ghost, UDim.new(0, 5))
    local ghostEdge = Instance.new("UIStroke")
    ghostEdge.Thickness = 1.5
    ghostEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    W.paint(ghostEdge, "Color", "TextSecondary")
    ghostEdge.Parent = ghost
    parts.rail = rail
    parts.area = area
    parts.ring = ring
    parts.ghost = ghost
    parts.ghostEdge = ghostEdge
    parts.railCatcher = makeCatcher(rail, "RailInput")
    parts.pins = {}
end

-- Which stop (with a step either way), its time, and Remove.
local function buildStopBar(parts)
    local row = W.makeRowFrame(parts.panel, "StopBar", 4)
    W.addListLayout(row, "RowGap", Enum.FillDirection.Horizontal).VerticalAlignment = Enum.VerticalAlignment.Center
    local stepper = W.makeBlob("Stepper", row)
    stepper.AutomaticSize = Enum.AutomaticSize.X
    stepper.Size = UDim2.fromScale(0, 1)
    stepper.LayoutOrder = 1
    W.addListLayout(stepper, 0, Enum.FillDirection.Horizontal).VerticalAlignment = Enum.VerticalAlignment.Center
    local function stepButton(name, glyph, order)
        local button = Instance.new("TextButton")
        button.Name = name
        button.BackgroundTransparency = 1
        button.Text = glyph
        button.LayoutOrder = order
        W.lay(button, "Size", function()
            return UDim2.new(0, LAYOUT.Row - 6, 1, 0)
        end)
        TypeScale.style(button, "Glyph")
        W.paint(button, "TextColor3", "TextSecondary")
        button.Parent = stepper
        return button
    end
    parts.previous = stepButton("Previous", "\u{2039}", 1)
    parts.stepText = makeFitLabel(stepper, "Which", "Label", "TextPrimary", 2)
    parts.nextButton = stepButton("Next", "\u{203A}", 3)
    makeFitLabel(row, "AtLabel", "Caption", "TextSecondary", 2).Text = "at"
    local timeBox, timeField = W.makeTextField(row, "Time", "", Enum.TextXAlignment.Left)
    timeField.LayoutOrder = 3
    W.lay(timeField, "Size", function()
        return UDim2.new(0, LAYOUT.Text * 4 + LAYOUT.FieldPad * 2, 1, 0)
    end)
    local gap = Instance.new("Frame")
    gap.Name = "Gap"
    gap.BackgroundTransparency = 1
    gap.LayoutOrder = 4
    gap.Parent = row
    makeFill(gap)
    parts.stopBar = row
    parts.timeBox = timeBox
    parts.remove = W.makeTextButton(row, "Remove", "Remove", 5, "Danger")
end

-- The selected stop's colour: the wheel, and beside it the colour it had, the hex and
-- Copy; then R G B and the effect's colours. Returns false where the wheel cannot be
-- drawn.
local function buildPick(parts, setColor)
    local row = Instance.new("Frame")
    row.Name = "Pick"
    row.BackgroundTransparency = 1
    row.LayoutOrder = 6
    -- As tall as the wheel or the column beside it, whichever is taller.
    row.Size = UDim2.fromScale(1, 0)
    row.AutomaticSize = Enum.AutomaticSize.Y
    row.Parent = parts.panel
    W.addListLayout(row, "RowGap", Enum.FillDirection.Horizontal)
    local wheel = Wheel.new(row, function(room)
        return math.clamp(room * WHEEL_SHARE, 80, 280)
    end, function(h, s, v)
        setColor(Color3.fromHSV(h, s, v), "wheel")
    end)
    if not wheel then
        return false
    end
    wheel.frame.LayoutOrder = 1
    local side = Instance.new("Frame")
    side.Name = "Side"
    side.BackgroundTransparency = 1
    side.Size = UDim2.fromScale(0, 0)
    side.AutomaticSize = Enum.AutomaticSize.Y
    side.LayoutOrder = 2
    side.Parent = row
    makeFill(side)
    W.addListLayout(side, "RowGap")
    parts.pickRow = row
    parts.wheel = wheel
    parts.wasNow = Controls.wasNow(side, 1, function()
        if parts.wasColor then
            setColor(parts.wasColor)
        end
    end)
    parts.hex = Controls.hex(side, 2, setColor, true)
    parts.channels = Controls.channels(parts.panel, 7, setColor)
    parts.effectRow = Controls.swatches(parts.panel, 8, "In this effect", setColor)
    return true
end

-- The sequence as code, shown in place of the stop rows: copied with Ctrl+C, or edited
-- and imported (CodeIO writes and reads it).
local function buildCode(parts)
    local field = W.makeBlob("Code", parts.panel)
    field.LayoutOrder = 14
    W.lay(field, "Size", function()
        return UDim2.new(1, 0, 0, LAYOUT.Row * 6)
    end)
    local box = Instance.new("TextBox")
    box.Name = "CodeBox"
    box.BackgroundTransparency = 1
    box.MultiLine = true
    box.ClearTextOnFocus = false
    box.TextWrapped = true
    box.TextXAlignment = Enum.TextXAlignment.Left
    box.TextYAlignment = Enum.TextYAlignment.Top
    box.Size = UDim2.fromScale(1, 1)
    TypeScale.style(box, "Caption")
    W.paint(box, "TextColor3", "TextPrimary")
    box.Parent = field
    W.addPadding(box, 6, 6, 6, 6)
    local note = Controls.note(parts.panel, 15, "")
    note.Name = "CodeNote"
    local buttons, actions = W.makeButtonRow(parts.panel, "CodeActions", {
        { name = "Back", text = "Back", role = "TextSecondary" },
        { name = "Import", text = "Import", role = "Success" }
    }, 16)
    parts.codeBox = box
    parts.codeNote = note
    parts.codeBack = buttons[1]
    parts.codeImport = buttons[2]
    parts.coding = { field, note, actions }
end

-- The title bar's menu: Copy, Paste, Code, Reset to the start.
local function buildMenu(parts, screenGui)
    local menu = W.makeMenu(screenGui, "StopsMenu", PanelSizes.of("StopsMenu"))
    menu.ZIndex = 20
    parts.menu = menu
    parts.copyItem = W.makeMenuItem(menu, "Copy", "Copy", 1)
    parts.pasteItem = W.makeMenuItem(menu, "Paste", "Paste", 2)
    parts.codeItem = W.makeMenuItem(menu, "Code", "Code", 3)
    parts.resetItem = W.makeMenuItem(menu, "Reset", "Reset to the start", 4)
end

-- Each stop's tier: the first, or the second where the first is crowded and the second is
-- not.
local function tiersOf(stops, width)
    local lastX = { -math.huge, -math.huge }
    local tiers = {}
    local twoTiers = false
    for index, stop in ipairs(stops) do
        local x = stop.time * width
        local tier = 1
        if x - lastX[1] < CROWDED and x - lastX[2] >= CROWDED then
            tier = 2
        end
        lastX[tier] = x
        tiers[index] = tier
        twoTiers = twoTiers or tier == 2
    end
    return tiers, twoTiers
end

-- The pins where their stops stand, the selected one ringed and raised, a pin dragged off
-- the rail faded below it.
local function drawPins(parts, editor, drag)
    local stops = editor._stops
    local tiers, twoTiers = tiersOf(stops, parts.area.AbsoluteSize.X)
    parts.rail.Size = UDim2.new(1, 0, 0, RAIL_HEIGHT + (twoTiers and TIER_DROP or 0))
    for index, stop in ipairs(stops) do
        local pin = parts.pins[index]
        if not pin then
            pin = makePin(parts.area)
            parts.pins[index] = pin
        end
        local picked = index == editor._selectedIndex
        local gone = drag ~= nil and drag.index == index and drag.gone
        local top = STEM + (tiers[index] - 1) * TIER_DROP + (gone and TIER_DROP or 0)
        pin.Visible = true
        pin.BackgroundColor3 = stop.color
        pin.BackgroundTransparency = gone and 0.55 or 0
        local size = picked and UDim2.fromOffset(PICKED_WIDTH, PICKED_HEIGHT) or UDim2.fromOffset(PIN_WIDTH, PIN_HEIGHT)
        if pin:GetAttribute("Picked") ~= picked then
            pin:SetAttribute("Picked", picked)
            TweenService:Create(pin, GROW, { Size = size }):Play()
        end
        pin.Position = UDim2.new(stop.time, 0, 0, picked and top - 2 or top)
        pin.ZIndex = picked and 5 or 4
        pin.Stem.Size = UDim2.fromOffset(2, top)
        pin.Grip.Visible = index == 1 or index == #stops
        if picked then
            parts.ring.Visible = not gone
            parts.ring.Position = UDim2.new(stop.time, 0, 0, top - 5)
        end
    end
    for index = #stops + 1, #parts.pins do
        parts.pins[index].Visible = false
    end
end

-- The pin under a point on screen (the nearest where two overlap), or nil.
local function pinAt(parts, count, point)
    local best, bestDistance = nil, math.huge
    for index = 1, count do
        local pin = parts.pins[index]
        if pin and pin.Visible then
            local centre = pin.AbsolutePosition + pin.AbsoluteSize / 2
            local dx = math.abs(point.X - centre.X)
            local dy = math.abs(point.Y - centre.Y)
            local distance = dx * dx + dy * dy
            if dx <= pin.AbsoluteSize.X / 2 + 3 and dy <= pin.AbsoluteSize.Y / 2 + 6 and distance < bestDistance then
                best, bestDistance = index, distance
            end
        end
    end
    return best
end

local function isOver(frame, point)
    local corner = frame.AbsolutePosition
    local size = frame.AbsoluteSize
    return point.X >= corner.X and point.Y >= corner.Y and point.X <= corner.X + size.X and point.Y <= corner.Y + size.Y
end

-- The strip and the rail: select, add, drag, drag off to remove, the "+" under the
-- pointer.
local function wireRail(parts, editor, view, connect)
    local function timeAt(x)
        return math.clamp((x - parts.area.AbsolutePosition.X) / math.max(parts.area.AbsoluteSize.X, 1), 0, 1)
    end
    local function full()
        return #editor._stops >= editor.MOST_STOPS
    end
    connect(parts.stripCatcher.InputBegan, function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return
        end
        local time = timeAt(input.Position.X)
        local nearest, nearestDistance = 1, math.huge
        for index, stop in ipairs(editor._stops) do
            if math.abs(stop.time - time) < nearestDistance then
                nearest, nearestDistance = index, math.abs(stop.time - time)
            end
        end
        view.select(nearest)
    end)
    connect(parts.railCatcher.InputBegan, function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return
        end
        local point = Vector2.new(input.Position.X, input.Position.Y)
        local index = pinAt(parts, #editor._stops, point)
        if index then
            parts.drag = { index = index, gone = false }
            parts.ghost.Visible = false
            view.select(index)
        elseif not full() then
            editor:_addStopAt(math.clamp(timeAt(point.X), 0.001, 0.999))
        end
    end)
    connect(parts.railCatcher.InputChanged, function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseMovement or parts.drag then
            return
        end
        local point = Vector2.new(input.Position.X, input.Position.Y)
        parts.ghost.Visible = pinAt(parts, #editor._stops, point) == nil
        parts.ghost.Position = UDim2.new(timeAt(point.X), 0, 0, STEM)
        parts.ghost.TextTransparency = full() and 0.75 or 0.2
        parts.ghostEdge.Transparency = full() and 0.75 or 0.35
    end)
    connect(parts.railCatcher.MouseLeave, function()
        parts.ghost.Visible = false
    end)
    connect(UserInputService.InputChanged, function(input)
        local drag = parts.drag
        if not drag or input.UserInputType ~= Enum.UserInputType.MouseMovement then
            return
        end
        local stops = editor._stops
        if not stops[drag.index] then
            parts.drag = nil
            return
        end
        -- An end stop stays put: pressing it changes nothing, so nothing is previewed.
        local inside = drag.index > 1 and drag.index < #stops
        if not inside then
            return
        end
        local wasGone = drag.gone
        drag.gone = #stops > 2
            and input.Position.Y > parts.rail.AbsolutePosition.Y + parts.rail.AbsoluteSize.Y + OFF_RAIL
        if drag.gone then
            if not wasGone then
                view.render()
            end
            return
        end
        drag.index = editor:_moveStop(drag.index, math.clamp(timeAt(input.Position.X), 0.001, 0.999))
        view.edited()
    end)
    connect(UserInputService.InputEnded, function(input)
        if not parts.drag or input.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return
        end
        local gone = parts.drag.gone
        parts.drag = nil
        if gone then
            editor:_deleteSelected()
        else
            view.render()
        end
    end)
    connect(parts.area:GetPropertyChangedSignal("AbsoluteSize"), function()
        if parts.panel.Visible then
            drawPins(parts, editor, parts.drag)
        end
    end)
end

-- The page switch, the stop bar, the tools, close, and the Delete key over the panel.
local function wireStopControls(parts, editor, view, connect)
    connect(parts.previous.Activated, function()
        view.select(math.max((editor._selectedIndex or 1) - 1, 1))
    end)
    connect(parts.nextButton.Activated, function()
        view.select(math.min((editor._selectedIndex or 1) + 1, #editor._stops))
    end)
    connect(parts.remove.Activated, function()
        editor:_deleteSelected()
    end)
    -- A typed time moves an inner stop between its neighbours; anything else shows the
    -- time back.
    connect(parts.timeBox.FocusLost, function()
        if not editor:_setStopTime(editor._selectedIndex, tonumber(parts.timeBox.Text)) then
            view.render()
        end
    end)
    connect(parts.tools[1].Activated, function()
        editor:_reverse()
    end)
    connect(parts.tools[2].Activated, function()
        editor:_evenSpacing()
    end)
    connect(parts.tools[3].Activated, function()
        editor:_smoothHues()
    end)
    connect(parts.stopsTab.Activated, function()
        view.showPage("stops")
    end)
    connect(parts.presetsTab.Activated, function()
        view.showPage("presets")
    end)
    connect(parts.bar.close.Activated, function()
        editor:Close()
    end)
    Controls.watchPlaced(parts.panel, parts.bar.dragHandle, function()
        editor._placedByHand = true
    end)
    local hovering = false
    connect(parts.panel.MouseEnter, function()
        hovering = true
    end)
    connect(parts.panel.MouseLeave, function()
        hovering = false
    end)
    connect(UserInputService.InputBegan, function(input)
        local key = input.KeyCode
        if
            (key == Enum.KeyCode.Delete or key == Enum.KeyCode.Backspace)
            and hovering
            and parts.panel.Visible
            and parts.page == "stops"
            and not UserInputService:GetFocusedTextBox()
        then
            editor:_deleteSelected()
        end
    end)
end

-- The menu's items, its button, a press elsewhere closing it; the code's Back and Import.
local function wireMenu(parts, editor, view, connect)
    local menu = parts.menu
    local function closeMenu()
        menu.Visible = false
    end
    parts.closeMenu = closeMenu
    connect(parts.more.Activated, function()
        if menu.Visible then
            closeMenu()
            return
        end
        parts.pasteItem.TextTransparency = SequenceClipboard.get("ColorSequence") and 0 or 0.5
        local scale = W._getScale(parts.panel)
        local corner = (parts.more.AbsolutePosition + parts.more.AbsoluteSize) / scale
        menu.Visible = true
        menu.Position = UDim2.fromOffset(corner.X - menu.AbsoluteSize.X / scale, corner.Y)
    end)
    connect(UserInputService.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 and menu.Visible then
            local point = Vector2.new(input.Position.X, input.Position.Y)
            if not isOver(menu, point) and not isOver(parts.more, point) then
                closeMenu()
            end
        end
    end)
    connect(parts.copyItem.Activated, function()
        closeMenu()
        editor:_copy()
    end)
    connect(parts.pasteItem.Activated, function()
        closeMenu()
        if editor:_paste() and parts.page == "code" then
            view.showPage("stops")
        end
    end)
    connect(parts.codeItem.Activated, function()
        closeMenu()
        view.showPage(parts.page == "code" and "stops" or "code")
    end)
    connect(parts.resetItem.Activated, function()
        closeMenu()
        editor:_reload()
    end)
    connect(parts.codeBack.Activated, function()
        view.showPage("stops")
    end)
    connect(parts.codeImport.Activated, function()
        local loaded, why = editor:_loadCodeString(parts.codeBox.Text)
        if not loaded then
            parts.codeNote.Text = why
            return
        end
        view.showPage("stops")
    end)
end

-- The stop bar and the colour pieces for the selected stop.
local function showStop(parts, editor, from)
    local stops = editor._stops
    local index = editor._selectedIndex
    local stop = stops[index]
    parts.stepText.Text = string.format("%d of %d", index, #stops)
    parts.previous.TextTransparency = index > 1 and 0 or 0.6
    parts.nextButton.TextTransparency = index < #stops and 0 or 0.6
    local inside = index > 1 and index < #stops
    if not parts.timeBox:IsFocused() then
        parts.timeBox.Text = string.format("%.3f", stop.time)
    end
    parts.timeBox.TextEditable = inside
    parts.timeBox.TextTransparency = inside and 0 or 0.4
    parts.remove.TextTransparency = (inside and #stops > 2) and 0 or 0.6

    if from ~= "wheel" then
        local h, s, v = stop.color:ToHSV()
        if s == 0 then
            h = parts.wheel:get()
        end
        parts.wheel:set(h, s, v)
    end
    parts.wasNow:set(parts.wasColor, stop.color)
    parts.hex:set(stop.color)
    parts.channels:set(stop.color)
    parts.effectRow:set(parts.effectColors, stop.color)
end

function ViewStops.build(editor)
    local panel = W.makePanel(editor._screenGui, "ColorGradientEditor", PanelSizes.of("ColorStops"))
    panel.Visible = false
    panel.ZIndex = 8
    -- Its home for PanelPersistence's Reset Layout; every Open places it again until it
    -- is dragged.
    panel.Position = UDim2.fromScale(0.35, 0.25)
    local parts = { panel = panel, effectColors = {}, page = "stops" }
    local view = { panel = panel }
    local connections = {}
    local function connect(signal, handler)
        table.insert(connections, signal:Connect(handler))
    end
    local function setColor(color, from)
        local stop = editor._stops[editor._selectedIndex or 0]
        if stop then
            stop.color = color
            view.edited(from)
        end
    end

    buildTitleBar(parts)
    parts.live = Controls.liveLine(panel, 1)
    buildStrip(parts)
    buildRail(parts)
    buildStopBar(parts)
    local stopsBreak = W.makeGroupBreak(panel, 5)
    if not buildPick(parts, setColor) then
        panel:Destroy()
        return nil
    end
    local colourBreak = W.makeGroupBreak(panel, 9)
    local toolsRow
    parts.tools, toolsRow = W.makeButtonRow(panel, "Tools", {
        { name = "Reverse", text = "Reverse" },
        { name = "Even", text = "Even spacing" },
        { name = "Hues", text = "Smooth hues" }
    }, 10)
    local footerBreak = W.makeGroupBreak(panel, 12)
    parts.footer = Controls.footer(panel, 13, function()
        editor:Close()
    end, function()
        editor:_apply()
    end)
    parts.store = Presets.stored(editor._settings)
    parts.presets = Presets.build(panel, 11, {
        onPick = function(sequence)
            editor:_load(sequence)
        end,
        onSave = function()
            parts.store.add(editor._stopsToCS(editor._stops))
            view.render()
        end,
        onRemove = function(index)
            parts.store.remove(index)
            view.render()
        end
    })
    view.presets = parts.presets
    buildCode(parts)
    buildMenu(parts, editor._screenGui)
    parts.pages = {
        stops = {
            parts.stripRow,
            parts.rail,
            parts.stopBar,
            stopsBreak,
            parts.pickRow,
            parts.channels.frame,
            parts.effectRow.frame,
            colourBreak,
            toolsRow,
            footerBreak,
            parts.footer.frame
        },
        presets = { parts.stripRow, parts.presets.frame, footerBreak, parts.footer.frame },
        code = parts.coding
    }

    function view.render(from)
        local stops = editor._stops
        if #stops == 0 then
            return
        end
        editor._selectedIndex = math.clamp(editor._selectedIndex or 1, 1, #stops)
        local stop = stops[editor._selectedIndex]
        -- Was: the colour the stop had when it was selected.
        if stop ~= parts.wasFor then
            parts.wasFor = stop
            parts.wasColor = stop.color
        end
        local sequence = editor._stopsToCS(stops)
        parts.ramp.Color = sequence
        parts.timeLine.Position = UDim2.new(stop.time, 0, 0, -3)
        parts.timeLine.Visible = parts.page ~= "presets"
        local most = editor.MOST_STOPS
        local count = string.format("%d of %d stops", #stops, most)
        parts.footer.status.Text = #stops >= most and count .. ", the most a color sequence holds" or count
        -- Each page draws only its own pieces: a colour row shows itself when it has
        -- colours.
        if parts.page == "presets" then
            parts.presets:set(parts.store.get(), sequence)
        elseif parts.page == "stops" then
            drawPins(parts, editor, parts.drag)
            showStop(parts, editor, from)
        end
    end

    -- A change to the stops: drawn, and sent to what the editor was opened for.
    function view.edited(from)
        view.render(from)
        editor:_firePreview()
    end

    function view.select(index)
        editor._selectedIndex = index
        view.render()
    end

    function view.showPage(name)
        parts.page = name
        local shown = {}
        for _, row in ipairs(parts.pages[name]) do
            shown[row] = true
        end
        for _, rows in pairs(parts.pages) do
            for _, row in ipairs(rows) do
                row.Visible = shown[row] == true
            end
        end
        W.paintSegment(parts.stopsTab, name ~= "presets")
        W.paintSegment(parts.presetsTab, name == "presets")
        if name ~= "code" then
            view.render()
            return
        end
        parts.codeNote.Text = "Ctrl+C copies it. Paste a ColorSequence.new over it, then Import."
        parts.codeBox.Text = editor:_csToCodeString()
        parts.codeBox:CaptureFocus()
        parts.codeBox.SelectionStart = 1
        parts.codeBox.CursorPosition = #parts.codeBox.Text + 1
    end

    -- Beside the row that opened it, else at `position`, unless the user has put it
    -- somewhere.
    function view.open(title, options, position)
        options = options or {}
        local name = options.title or title
        if name == nil or name == "" then
            name = "Color"
        end
        parts.live:set(name, options)
        parts.bar.title.Text = parts.live.frame.Visible and "Color over life" or name
        parts.effectColors = options.items and EffectColors.of(options.items, EffectColors.MOST) or {}
        parts.wasFor = nil
        view.showPage("stops")
        if editor._placedByHand then
            return
        end
        if position and not options.anchor then
            panel.Position = position
        else
            Controls.place(panel, editor._screenGui, options.anchor)
        end
    end

    function view.close()
        parts.closeMenu()
        parts.drag = nil
        parts.ghost.Visible = false
    end

    function view.destroy()
        for _, connection in ipairs(connections) do
            connection:Disconnect()
        end
        connections = {}
        parts.wheel:destroy()
        parts.menu:Destroy()
        panel:Destroy()
    end

    wireRail(parts, editor, view, connect)
    wireStopControls(parts, editor, view, connect)
    wireMenu(parts, editor, view, connect)
    return view
end

return ViewStops
