--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ViewCompact/Shell: the outline of the compact graph window: one frame for the plot and the bottom
    row, with a tab for the window's controls on its top edge at the right.
      Shell.build(screenGui, metrics, width, height) -> shell
        shell.panel    the rectangle around frame and tab, as the rest of the UI knows the window:
                       moved, resized, stacked and kept on screen as one
        shell.body     the visible frame under the tab; the popovers are its children
        shell.content  the body inside its padding (Metrics.FramePad)
        shell.tab      the tab's surface, for the window's controls
        shell.grips    the move handles: the tab behind its controls (dotted grip at its left end)
                       and the frame's border on all four sides
    The panel draws nothing and takes no input, so the 3D view left of the tab stays clickable. Body
    and tab register as panels for theme repaints; a theme's background image lies under the body
    alone (Widgets.attachPanelBackground), the tab stays solid. Widgets.makeResizable gets the tab's
    height as top inset and grabMoves: the tab is layered above the resize handles, and a border
    pressed before its resize glow shows moves the window.
]]

local UIBuilder = script.Parent.Parent.Parent.UIBuilder
local UIConstants = require(UIBuilder.Constants)
local W = require(UIBuilder.Widgets)
local T = UIConstants.T
local LAYOUT = UIConstants.LAYOUT

-- The outlines are drawn one offset outside their frames; the panel clips, so its frames
-- keep that far from its edges.
local OUTLINE = 1
-- Above the resize handles' layer (8).
local TAB_LAYER = 9
-- The grip: a block of dots in the middle of the room kept for it at the tab's left end.
local DOT = 2
local DOT_GAP = 2
local DOT_ROWS = 3
local DOT_COLUMNS = 4

local Shell = {}

local function makeHandle(parent, name, position, size)
    local handle = Instance.new("TextButton")
    handle.Name = name
    handle.BackgroundTransparency = 1
    handle.Text = ""
    handle.AutoButtonColor = false
    handle.Position = position
    handle.Size = size
    handle.Parent = parent
    return handle
end

-- Returns the dots, for the hover feedback.
local function buildGripDots(tab, metrics)
    local width = DOT_COLUMNS * DOT + (DOT_COLUMNS - 1) * DOT_GAP
    local height = DOT_ROWS * DOT + (DOT_ROWS - 1) * DOT_GAP

    local block = Instance.new("Frame")
    block.Name = "GripDots"
    block.BackgroundTransparency = 1
    block.AnchorPoint = Vector2.new(0, 0.5)
    block.Position = UDim2.new(0, metrics.TabPad + math.floor((metrics.Grip - width) / 2), 0.5, 0)
    block.Size = UDim2.fromOffset(width, height)
    block.Parent = tab

    local dots = {}
    for row = 0, DOT_ROWS - 1 do
        for column = 0, DOT_COLUMNS - 1 do
            local dot = Instance.new("Frame")
            dot.Name = "Dot"
            dot.BorderSizePixel = 0
            dot.Position = UDim2.fromOffset(column * (DOT + DOT_GAP), row * (DOT + DOT_GAP))
            dot.Size = UDim2.fromOffset(DOT, DOT)
            W.paint(dot, "BackgroundColor3", "TextSecondary")
            dot.Parent = block
            table.insert(dots, dot)
        end
    end
    return dots
end

-- The tab: a rounded surface taller than the strip it shows in, so its bottom corners and
-- its bottom outline are cut off and its sides run straight down onto the body's top
-- edge. It ends where the body's own corner starts to round.
local function buildTab(panel, metrics)
    local strip = Instance.new("Frame")
    strip.Name = "TabStrip"
    strip.BackgroundTransparency = 1
    strip.ClipsDescendants = true
    strip.AnchorPoint = Vector2.new(1, 0)
    W.lay(strip, "Position", function()
        return UDim2.new(1, -LAYOUT.BigCorner, 0, 0)
    end)
    -- Grip, switch, "..." and close, with the padding at both ends.
    W.lay(strip, "Size", function()
        local width = metrics.TabPad * 2 + metrics.Grip + metrics.Switch + LAYOUT.IconSlot * 2
        return UDim2.fromOffset(width + OUTLINE * 2, metrics.TabHeight)
    end)
    strip.ZIndex = TAB_LAYER
    strip.Parent = panel

    local tab = Instance.new("Frame")
    tab.Name = "Tab"
    tab.BackgroundColor3 = T.PanelBg
    tab.BorderSizePixel = 0
    tab.Position = UDim2.fromOffset(OUTLINE, OUTLINE)
    W.lay(tab, "Size", function()
        return UDim2.new(1, -OUTLINE * 2, 1, LAYOUT.BigCorner)
    end)
    tab.Active = true
    tab:SetAttribute("_opaquePanel", true)
    tab.Parent = strip
    W.addCorner(tab, "Big")
    W.addStroke(tab)
    table.insert(W.getThemed().panels, tab)

    -- The controls sit in the showing part of the tab, not in the part cut off below it.
    local face = Instance.new("Frame")
    face.Name = "Face"
    face.BackgroundTransparency = 1
    face.Size = UDim2.new(1, 0, 0, metrics.TabHeight - OUTLINE)
    face.Parent = tab

    local grip = makeHandle(face, "Grip", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0))
    local dots = buildGripDots(face, metrics)

    -- The dots light up under the cursor: the tab is where the window is picked up.
    local function paintDots(role)
        for _, dot in ipairs(dots) do
            dot.BackgroundColor3 = T[role]
        end
    end
    grip.MouseEnter:Connect(function()
        if W.pointerBlocked(grip) then
            return
        end
        paintDots("TextPrimary")
    end)
    grip.MouseLeave:Connect(function()
        paintDots("TextSecondary")
    end)

    return face, grip
end

-- The frame's border as handles: a strip along each side of the body, as wide as its
-- padding.
local function buildBorderHandles(body, pad)
    return {
        makeHandle(body, "GripTop", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, pad)),
        makeHandle(body, "GripBottom", UDim2.new(0, 0, 1, -pad), UDim2.new(1, 0, 0, pad)),
        makeHandle(body, "GripLeft", UDim2.new(0, 0, 0, pad), UDim2.new(0, pad, 1, -pad * 2)),
        makeHandle(body, "GripRight", UDim2.new(1, -pad, 0, pad), UDim2.new(0, pad, 1, -pad * 2))
    }
end

function Shell.build(screenGui, metrics, width, height)
    local pad = metrics.FramePad

    local panel = Instance.new("Frame")
    panel.Name = "GraphEditor"
    panel.BackgroundTransparency = 1
    panel.BorderSizePixel = 0
    panel.Position = UDim2.new(0.5, -width / 2, 0.5, -height / 2)
    panel.Size = UDim2.new(0, width, 0, height)
    panel.Visible = false
    panel.ZIndex = 6
    panel.ClipsDescendants = true
    panel.Parent = screenGui

    local body = Instance.new("Frame")
    body.Name = "Body"
    body.BackgroundColor3 = T.PanelBg
    body.BackgroundTransparency = T.PanelAlpha
    body.BorderSizePixel = 0
    body.Position = UDim2.new(0, OUTLINE, 0, metrics.TabHeight)
    body.Size = UDim2.new(1, -OUTLINE * 2, 1, -(metrics.TabHeight + OUTLINE))
    body.ClipsDescendants = true
    body.Active = true
    body.Parent = panel
    W.addCorner(body, "Big")
    W.addStroke(body)
    table.insert(W.getThemed().panels, body)
    W.attachPanelBackground(panel, body)
    W.makeResizable(panel, metrics.MinWidth, metrics.MinHeight, { topInset = metrics.TabHeight, grabMoves = true })

    local grips = buildBorderHandles(body, pad)

    local content = Instance.new("Frame")
    content.Name = "Content"
    content.BackgroundTransparency = 1
    content.Position = UDim2.new(0, pad, 0, pad)
    content.Size = UDim2.new(1, -pad * 2, 1, -pad * 2)
    content.Parent = body

    local tab, tabGrip = buildTab(panel, metrics)
    table.insert(grips, tabGrip)

    return {
        panel = panel,
        body = body,
        content = content,
        tab = tab,
        grips = grips
    }
end

return Shell
