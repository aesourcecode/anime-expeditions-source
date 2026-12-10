--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    BuildToolbar  -  the bottom edge of the screen: the particle counter and optimization indicator
    on the left, the menu button and its strip of panel toggles on the right.
    build(screenGui) -> { counter, counterLabel, optIndicator, optLabel, toggles }
      toggles = { emitToggle, propsToggle, counterToggle, qolToggle, settingsToggle, inventoryToggle,
      motionToggle, bar, menuBtn, strip, set }
    toggles.set(button, on) is the one way a toggle is lit. Wiring calls it for setting toggles (Emit,
    Properties, Motion); UIBuilder binds panel toggles (Counter, Tools, Settings, Inventory) to their
    panel's Visible, so they cannot drift. Every toggle starts dimmed. Wiring writes the counter and
    indicator texts. Classic lights a toggle by its text colour; other modes use WidgetSegments'
    strip, lit softly, and size the bar by the theme's row height (PanelSizes.bottomBarTop is its top).
]]

local C = require(script.Parent.Constants)
local W = require(script.Parent.Widgets)
local TypeScale = require(script.Parent.TypeScale)
local PanelSizes = require(script.Parent.PanelSizes)
local T = C.T
local LAYOUT = C.LAYOUT

local function buildCounter(sg)
    local c = W.makeBlob("ParticleCounter", sg, UDim2.new(0, 100, 0, 22))
    c.Position = UDim2.new(0, 12, 1, -34)
    local l = Instance.new("TextLabel")
    l.Name = "Label"
    l.BackgroundTransparency = 1
    l.Text = "0 particles"
    l.TextColor3 = T.MutedGold
    l.Font = T.Font
    l.TextSize = 10
    l.Size = UDim2.new(1, 0, 1, 0)
    l.Parent = c
    return c, l
end
local function buildOptIndicator(sg)
    local c = W.makeBlob("OptIndicator", sg, UDim2.new(0, 160, 0, 22))
    c.Position = UDim2.new(0, 118, 1, -34)
    c.Visible = false
    local l = Instance.new("TextLabel")
    l.Name = "Label"
    l.BackgroundTransparency = 1
    l.Text = "Optimization: --"
    l.TextColor3 = T.MutedGold
    l.Font = T.Font
    l.TextSize = 10
    l.Size = UDim2.new(1, 0, 1, 0)
    l.Parent = c
    return c, l
end

local function buildToggles(sg)
    local bar = Instance.new("Frame")
    bar.Name = "ToggleBar"
    bar.BackgroundTransparency = 1
    bar.AnchorPoint = Vector2.new(1, 0)
    bar.Position = UDim2.new(1, -12, 1, -34)
    bar.Size = UDim2.new(0, 0, 0, 24)
    bar.AutomaticSize = Enum.AutomaticSize.X
    bar.Parent = sg
    W.addListLayout(bar, 3, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right)

    local menuBtn = W.makeButton("MenuToggle", bar, "\u{2261}", UDim2.new(0, 24, 0, 24), T.Gold)
    menuBtn.TextSize = 16
    menuBtn.LayoutOrder = 100

    local strip = Instance.new("Frame")
    strip.Name = "Strip"
    strip.BackgroundColor3 = T.PanelBg
    strip.BackgroundTransparency = T.PanelAlpha
    strip.Size = UDim2.new(0, 0, 0, 24)
    strip.AutomaticSize = Enum.AutomaticSize.X
    strip.Visible = false
    strip.LayoutOrder = 0
    strip.BorderSizePixel = 0
    strip.Parent = bar
    W.addCorner(strip)
    W.addStroke(strip)
    table.insert(W.getThemed().panels, strip)
    local sp = Instance.new("UIPadding")
    sp.PaddingLeft = UDim.new(0, 3)
    sp.PaddingRight = UDim.new(0, 3)
    sp.Parent = strip
    local sl = Instance.new("UIListLayout")
    sl.Padding = UDim.new(0, 3)
    sl.FillDirection = Enum.FillDirection.Horizontal
    sl.SortOrder = Enum.SortOrder.LayoutOrder
    sl.HorizontalAlignment = Enum.HorizontalAlignment.Right
    sl.VerticalAlignment = Enum.VerticalAlignment.Center
    sl.Parent = strip

    local function makeStripBtn(name, text, color, lo)
        local b = W.makeButton(name, strip, text, UDim2.new(0, 0, 0, 20), color)
        b.AutomaticSize = Enum.AutomaticSize.X
        b.TextSize = 9
        b.LayoutOrder = lo
        local p = Instance.new("UIPadding")
        p.PaddingLeft = UDim.new(0, 6)
        p.PaddingRight = UDim.new(0, 6)
        p.Parent = b
        return b
    end

    local eb = makeStripBtn("EmitToggle", "Emit", T.DarkGold, 0)
    local pb = makeStripBtn("PropsToggle", "Properties", T.DarkGold, 1)
    local cb = makeStripBtn("CounterToggle", "Counter", T.DarkGold, 2)
    local qb = makeStripBtn("QolToggle", "Tools", T.DarkGold, 3)
    local sb = makeStripBtn("SettingsToggle", "Settings", T.DarkGold, 4)
    local ib = makeStripBtn("InventoryToggle", "Inventory", T.DarkGold, 5)
    local mb = makeStripBtn("MotionToggle", "Motion", T.DarkGold, 6)

    menuBtn.Activated:Connect(function()
        strip.Visible = not strip.Visible
    end)

    local function set(button, on)
        button.TextColor3 = on and T.Gold or T.DarkGold
    end
    return {
        emitToggle = eb,
        propsToggle = pb,
        settingsToggle = sb,
        counterToggle = cb,
        qolToggle = qb,
        inventoryToggle = ib,
        motionToggle = mb,
        bar = bar,
        menuBtn = menuBtn,
        strip = strip,
        set = set
    }
end

local function buildClassic(sg)
    local counter, counterLabel = buildCounter(sg)
    local optIndicator, optLabel = buildOptIndicator(sg)
    return {
        counter = counter,
        counterLabel = counterLabel,
        optIndicator = optIndicator,
        optLabel = optLabel,
        toggles = buildToggles(sg)
    }
end

-- Distance of the bar from the left and right screen edges.
local SIDE_MARGIN = 12
-- Text inset inside a status box.
local BOX_PADDING = 10

-- A status box as wide as its text. Returns the box and its label.
local function makeStatusBox(parent, name, text, order)
    local box = W.makeBlob(name, parent, UDim2.new(0, 0, 1, 0))
    box.AutomaticSize = Enum.AutomaticSize.X
    box.LayoutOrder = order
    W.addPadding(box, BOX_PADDING, BOX_PADDING, 0, 0)

    local label = Instance.new("TextLabel")
    label.Name = "Label"
    label.BackgroundTransparency = 1
    label.Text = text
    label.Size = UDim2.new(0, 0, 1, 0)
    label.AutomaticSize = Enum.AutomaticSize.X
    TypeScale.style(label, "Label")
    label.TextColor3 = T.MutedGold
    label.Parent = box
    return box, label
end

local function buildModern(sg)
    local status = Instance.new("Frame")
    status.Name = "StatusBar"
    status.BackgroundTransparency = 1
    W.layProps(status, function()
        return {
            Position = UDim2.new(0, SIDE_MARGIN, 1, -PanelSizes.bottomBarTop()),
            Size = UDim2.new(0, 0, 0, LAYOUT.Row)
        }
    end)
    status.AutomaticSize = Enum.AutomaticSize.X
    status.Parent = sg
    W.addListLayout(status, "RowGap", Enum.FillDirection.Horizontal)

    local counter, counterLabel = makeStatusBox(status, "ParticleCounter", "0 particles", 0)
    local optIndicator, optLabel = makeStatusBox(status, "OptIndicator", "Optimization: --", 1)
    optIndicator.Visible = false

    local bar = Instance.new("Frame")
    bar.Name = "ToggleBar"
    bar.BackgroundTransparency = 1
    bar.AnchorPoint = Vector2.new(1, 0)
    W.layProps(bar, function()
        return {
            Position = UDim2.new(1, -SIDE_MARGIN, 1, -PanelSizes.bottomBarTop()),
            Size = UDim2.new(0, 0, 0, LAYOUT.Row)
        }
    end)
    bar.AutomaticSize = Enum.AutomaticSize.X
    bar.Parent = sg
    W.addListLayout(bar, "RowGap", Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right)

    local menuButton = W.makeActionButton(bar, "MenuToggle", "\u{2261}", 100, "TextHeading")
    W.lay(menuButton, "Size", function()
        return UDim2.new(0, LAYOUT.Row, 1, 0)
    end)
    TypeScale.style(menuButton, "Glyph")

    -- Its toggles only show what is on, several at once, so they are lit softly.
    local SOFT = { soft = true }
    local strip = W.makeSegmentStrip(bar, "Strip")
    -- The bar floats over the 3D view like the panels, so its strip takes the panels'
    -- colour.
    W.paint(strip, "BackgroundColor3", "PanelBg")
    strip.Size = UDim2.new(0, 0, 1, 0)
    strip.AutomaticSize = Enum.AutomaticSize.X
    strip.Visible = false
    strip.LayoutOrder = 0

    local toggles = {
        emitToggle = W.makeSegment(strip, "EmitToggle", "Emit", 0, SOFT),
        propsToggle = W.makeSegment(strip, "PropsToggle", "Properties", 1, SOFT),
        counterToggle = W.makeSegment(strip, "CounterToggle", "Counter", 2, SOFT),
        qolToggle = W.makeSegment(strip, "QolToggle", "Tools", 3, SOFT),
        settingsToggle = W.makeSegment(strip, "SettingsToggle", "Settings", 4, SOFT),
        inventoryToggle = W.makeSegment(strip, "InventoryToggle", "Inventory", 5, SOFT),
        motionToggle = W.makeSegment(strip, "MotionToggle", "Motion", 6, SOFT),
        bar = bar,
        menuBtn = menuButton,
        strip = strip,
        set = W.paintSegment
    }
    menuButton.Activated:Connect(function()
        strip.Visible = not strip.Visible
    end)

    return {
        counter = counter,
        counterLabel = counterLabel,
        optIndicator = optIndicator,
        optLabel = optLabel,
        toggles = toggles
    }
end

return function(sg)
    if C.MODE.Structure.Classic then
        return buildClassic(sg)
    end
    return buildModern(sg)
end
