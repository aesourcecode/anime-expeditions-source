--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    BuildHUD  -  the emit HUD: selection name, Emit / Delay / Duration inputs, the Emit button,
    auto-emit, the enable toggle, and the Transform row under it.
    build(screenGui) -> refs: HUD, HUDPanel, NameLabel, StatusDot, EnabledIcon, HUDClose, EmitBox,
      EmitRow, DelayBox, DurationBox, EmitButton, AutoEmitButton, ToggleEnableButton, TransformRow,
      TransformButton, TransformMenuButton, TransformMenu, setAutoEmitLit(on) (the one way to tint
      the auto-emit icon).
    Wiring finds refs by name only, so Classic and the other modes may lay them out differently.
]]

local C = require(script.Parent.Constants)
local W = require(script.Parent.Widgets)
local TransformMenu = require(script.Parent.TransformMenu)
local TypeScale = require(script.Parent.TypeScale)
local PanelSizes = require(script.Parent.PanelSizes)
local T = C.T
local LAYOUT = C.LAYOUT

-- Status dot diameter and the gap between it and the selection name.
local DOT = 8
local DOT_GAP = 8
-- Between Emit, auto-emit and the enable toggle, and the extra room in front of the
-- toggle.
local ACTION_GAP = 8
local TOGGLE_LEAD = 4

-- Green while auto-emit runs; repainted after a theme change, as ThemeApply never matches
-- image tints.
local function wireAutoEmitIcon(refs, icon)
    local lit = false
    local function paintIcon()
        icon.ImageColor3 = lit and T.Green or T.MutedGold
    end
    function refs.setAutoEmitLit(on)
        lit = on
        paintIcon()
    end
    table.insert(W.getThemed().repaints, paintIcon)
    paintIcon()
end

local function buildClassic(screenGui)
    local hud = Instance.new("Frame")
    hud.Name = "HUD"
    hud.BackgroundTransparency = 1
    hud.Position = UDim2.new(0, LAYOUT.HudX, 0, LAYOUT.HudY)
    hud.Size = UDim2.new(0, LAYOUT.HudWidth, 0, 0)
    hud.AutomaticSize = Enum.AutomaticSize.Y
    hud.Parent = screenGui
    W.addListLayout(hud, 4)
    local panel = Instance.new("Frame")
    panel.Name = "Panel"
    panel.BackgroundColor3 = T.PanelBg
    panel.BackgroundTransparency = T.PanelAlpha
    panel.Size = UDim2.new(1, 0, 0, 0)
    panel.AutomaticSize = Enum.AutomaticSize.Y
    panel.Active = true
    panel.LayoutOrder = 0
    panel.Visible = false
    panel.Parent = hud
    W.addCorner(panel, "Big")
    W.addStroke(panel)
    W.addPadding(panel, 6, 6, 6, 6)
    W.addListLayout(panel, 4)
    table.insert(W.getThemed().panels, panel)
    W.attachPanelBackground(panel)
    local refs = {}

    local nameBar = W.makeBlob("NameBar", panel, UDim2.new(1, 0, 0, 26))
    nameBar.LayoutOrder = 0
    W.addPadding(nameBar, 6, 4, 0, 0)
    local dragH = Instance.new("TextButton")
    dragH.Name = "DragHandle"
    dragH.BackgroundTransparency = 1
    dragH.Text = ""
    dragH.Size = UDim2.new(1, 0, 1, 0)
    dragH.ZIndex = 2
    dragH.Parent = nameBar
    refs.StatusDot = Instance.new("Frame")
    refs.StatusDot.Name = "StatusDot"
    refs.StatusDot.BackgroundColor3 = T.Green
    refs.StatusDot.Size = UDim2.new(0, 6, 0, 6)
    refs.StatusDot.Position = UDim2.new(0, 0, 0.5, -3)
    refs.StatusDot.BorderSizePixel = 0
    refs.StatusDot.Parent = nameBar
    W.addCorner(refs.StatusDot, UDim.new(0, 3))
    refs.NameLabel = Instance.new("TextLabel")
    refs.NameLabel.Name = "NameLabel"
    refs.NameLabel.BackgroundTransparency = 1
    refs.NameLabel.Text = "No Selection"
    refs.NameLabel.TextColor3 = T.BrightGold
    refs.NameLabel.Font = T.Font
    refs.NameLabel.TextSize = 11
    refs.NameLabel.TextXAlignment = Enum.TextXAlignment.Left
    refs.NameLabel.TextTruncate = Enum.TextTruncate.AtEnd
    refs.NameLabel.Size = UDim2.new(1, -44, 1, 0)
    refs.NameLabel.Position = UDim2.new(0, 10, 0, 0)
    refs.NameLabel.Parent = nameBar
    refs.HUDClose = Instance.new("TextButton")
    refs.HUDClose.Name = "Close"
    refs.HUDClose.BackgroundTransparency = 1
    refs.HUDClose.Text = "X"
    refs.HUDClose.TextColor3 = T.DarkGold
    refs.HUDClose.Font = T.Font
    refs.HUDClose.TextSize = 10
    refs.HUDClose.Size = UDim2.new(0, 14, 1, 0)
    refs.HUDClose.Position = UDim2.new(1, -2, 0, 0)
    refs.HUDClose.AnchorPoint = Vector2.new(1, 0)
    refs.HUDClose.ZIndex = 3
    refs.HUDClose.Parent = nameBar
    local iconH = Instance.new("Frame")
    iconH.Name = "Icons"
    iconH.BackgroundTransparency = 1
    iconH.Size = UDim2.new(0, 32, 0, 16)
    iconH.Position = UDim2.new(1, -46, 0.5, -8)
    iconH.Parent = nameBar
    W.addListLayout(iconH, 2, Enum.FillDirection.Horizontal)
    refs.EnabledIcon = W.makeBlob("EnabledIcon", iconH, UDim2.new(0, 14, 0, 14))
    local el = Instance.new("TextLabel")
    el.BackgroundTransparency = 1
    el.Text = "E"
    el.TextColor3 = T.Gold
    el.Font = T.Font
    el.TextSize = 9
    el.Size = UDim2.new(1, 0, 1, 0)
    el.Parent = refs.EnabledIcon

    local function makeHudRow(name, labelText, lsz, defVal, lo)
        local row = Instance.new("Frame")
        row.Name = name
        row.BackgroundTransparency = 1
        row.Size = UDim2.new(1, 0, 0, 28)
        row.LayoutOrder = lo
        row.Parent = panel
        local lb = W.makeBlob(name .. "Label", row, UDim2.new(0, 44, 1, 0))
        local lt = Instance.new("TextLabel")
        lt.BackgroundTransparency = 1
        lt.Text = labelText
        lt.TextColor3 = T.Gold
        lt.Font = T.Font
        lt.TextSize = lsz
        lt.Size = UDim2.new(1, 0, 1, 0)
        lt.Parent = lb
        local iw = W.makeBlob(name .. "InputWrap", row, UDim2.new(1, -48, 1, 0))
        iw.Position = UDim2.new(0, 48, 0, 0)
        local tb = Instance.new("TextBox")
        tb.Name = name .. "Box"
        tb.BackgroundTransparency = 1
        tb.Text = defVal
        tb.TextColor3 = T.BrightGold
        tb.Font = T.Font
        tb.TextSize = 13
        tb.TextXAlignment = Enum.TextXAlignment.Right
        tb.ClearTextOnFocus = false
        tb.Size = UDim2.new(1, -8, 1, 0)
        tb.Position = UDim2.new(0, 4, 0, 0)
        tb.BorderSizePixel = 0
        tb.Parent = iw
        return tb
    end
    refs.EmitBox = makeHudRow("Emit", "Emit", 12, "1", 1)
    refs.EmitRow = refs.EmitBox.Parent.Parent
    refs.DelayBox = makeHudRow("Delay", "Delay", 12, "0", 2)
    refs.DurationBox = makeHudRow("Dur", "Duration", 9, "0", 3)
    local emitRow = refs.EmitBox.Parent.Parent
    local delayRow = refs.DelayBox.Parent.Parent
    local durRow = refs.DurationBox.Parent.Parent

    local btnRow = Instance.new("Frame")
    btnRow.Name = "ButtonRow"
    btnRow.BackgroundTransparency = 1
    btnRow.Size = UDim2.new(1, 0, 0, 28)
    btnRow.LayoutOrder = 4
    btnRow.Parent = panel
    W.addListLayout(btnRow, 3, Enum.FillDirection.Horizontal)
    refs.EmitButton = W.makeButton("EmitButton", btnRow, "Emit", UDim2.new(0, 80, 1, 0))
    refs.EmitButton.LayoutOrder = 0
    refs.AutoEmitButton = Instance.new("ImageButton")
    refs.AutoEmitButton.Name = "AutoEmitButton"
    refs.AutoEmitButton.BackgroundColor3 = T.BlobBg
    refs.AutoEmitButton.BackgroundTransparency = T.BlobAlpha
    refs.AutoEmitButton.Image = "rbxassetid://84619708295584"
    refs.AutoEmitButton.ImageColor3 = T.MutedGold
    refs.AutoEmitButton.ScaleType = Enum.ScaleType.Fit
    refs.AutoEmitButton.Size = UDim2.new(0, 28, 1, 0)
    refs.AutoEmitButton.BorderSizePixel = 0
    refs.AutoEmitButton.LayoutOrder = 1
    refs.AutoEmitButton.Parent = btnRow
    W.addCorner(refs.AutoEmitButton)
    W.addStroke(refs.AutoEmitButton)
    table.insert(W.getThemed().blobs, refs.AutoEmitButton)
    wireAutoEmitIcon(refs, refs.AutoEmitButton)
    local enWrap = W.makeBlob("EnableWrap", btnRow, UDim2.new(0, 38, 1, 0))
    enWrap.LayoutOrder = 2
    refs.ToggleEnableButton = W.makeToggle("ToggleEnable", enWrap)
    refs.ToggleEnableButton.Position = UDim2.new(0.5, -14, 0.5, -8)
    W.addCollapseButton(nameBar, { emitRow, delayRow, durRow, btnRow }, { arrowPos = UDim2.new(1, -16, 0, 0) })

    local transformRow = Instance.new("Frame")
    transformRow.Name = "TransformRow"
    transformRow.BackgroundTransparency = 1
    transformRow.Size = UDim2.new(0, 110, 0, 30)
    transformRow.LayoutOrder = 10
    transformRow.Visible = false
    transformRow.Parent = hud
    W.addListLayout(transformRow, 2, Enum.FillDirection.Horizontal)
    refs.TransformRow = transformRow
    refs.TransformButton = W.makeButton("TransformBtn", transformRow, "Transform", UDim2.new(0, 90, 1, 0))
    refs.TransformButton.TextSize = 12
    refs.TransformButton.LayoutOrder = 0
    -- The section headers' arrow glyph: the theme fonts have no small triangle.
    refs.TransformMenuButton =
        W.makeButton("TransformMenuBtn", transformRow, "\u{25BC}", UDim2.new(0, 18, 1, 0), T.MutedGold)
    refs.TransformMenuButton.TextSize = 8
    refs.TransformMenuButton.LayoutOrder = 1
    refs.TransformMenuButton.Visible = false
    refs.TransformMenu = TransformMenu.build(screenGui)
    W.makeDraggable(hud, dragH)
    refs.HUD = hud
    refs.HUDPanel = panel
    return refs
end

-- Transform + its "Transform as ..." caret, shown under the HUD when the selection can be
-- transformed.
local function buildTransformRow(hud, screenGui, refs)
    local row = Instance.new("Frame")
    row.Name = "TransformRow"
    row.BackgroundTransparency = 1
    W.lay(row, "Size", function()
        return UDim2.new(1, 0, 0, LAYOUT.Row + 4)
    end)
    row.LayoutOrder = 10
    row.Visible = false
    row.Parent = hud
    W.addListLayout(row, 4, Enum.FillDirection.Horizontal)
    refs.TransformRow = row

    refs.TransformButton = W.makeActionButton(row, "TransformBtn", "Transform", 0)
    W.lay(refs.TransformButton, "Size", function()
        return UDim2.new(1, -(LAYOUT.Row + 8), 1, 0)
    end)

    refs.TransformMenuButton = W.makeActionButton(row, "TransformMenuBtn", "\u{25BC}", 1)
    W.lay(refs.TransformMenuButton, "Size", function()
        return UDim2.new(0, LAYOUT.Row + 4, 1, 0)
    end)
    TypeScale.style(refs.TransformMenuButton, "Caption")
    refs.TransformMenuButton.Visible = false
    refs.TransformMenu = TransformMenu.build(screenGui)
end

local function buildModern(screenGui)
    local refs = {}
    -- As wide as the title needs: about fifteen characters plus the dot, arrow, close and
    -- padding, which differ by mode, so a fixed width would cut the name in one mode and
    -- not another.
    local function headerControls()
        return DOT + DOT_GAP + LAYOUT.IconSlot * 2 + 4
    end
    local function width()
        return PanelSizes.get().HUDTitle + headerControls() + LAYOUT.PanelPad * 2
    end
    local labelWidth = PanelSizes.of("HUDLabel")

    local hud = Instance.new("Frame")
    hud.Name = "HUD"
    hud.BackgroundTransparency = 1
    W.layProps(hud, function()
        return { Position = UDim2.new(0, LAYOUT.HudX, 0, LAYOUT.HudY), Size = UDim2.new(0, width(), 0, 0) }
    end)
    hud.AutomaticSize = Enum.AutomaticSize.Y
    hud.Parent = screenGui
    W.addListLayout(hud, 4)

    local panel = W.makePanel(hud, "Panel", width)
    panel.LayoutOrder = 0
    panel.Visible = false

    local bar = W.makeTitleBar(panel, "No Selection", 0)
    TypeScale.style(bar.title, "Group")
    bar.title.Position = UDim2.new(0, DOT + DOT_GAP, 0, 0)
    W.lay(bar.title, "Size", function()
        return UDim2.new(1, -headerControls(), 1, 0)
    end)
    refs.NameLabel = bar.title
    refs.HUDClose = bar.close

    local dot = Instance.new("Frame")
    dot.Name = "StatusDot"
    dot.BorderSizePixel = 0
    dot.BackgroundColor3 = T.Green
    dot.AnchorPoint = Vector2.new(0, 0.5)
    dot.Position = UDim2.new(0, 0, 0.5, 0)
    dot.Size = UDim2.new(0, DOT, 0, DOT)
    dot.Parent = bar.header
    W.addCorner(dot, UDim.new(1, 0))
    refs.StatusDot = dot

    -- Left empty: the status dot already shows what an "E" badge would. Wiring still
    -- switches its Visible.
    local enabledHolder = Instance.new("Frame")
    enabledHolder.Name = "EnabledIcon"
    enabledHolder.BackgroundTransparency = 1
    enabledHolder.Size = UDim2.new(0, 0, 0, 0)
    enabledHolder.Parent = bar.header
    refs.EnabledIcon = enabledHolder

    local emitRow
    refs.EmitBox, emitRow = W.makeNumberRow(panel, "Emit", "Emit", "1", labelWidth, 1)
    refs.EmitRow = emitRow
    local delayRow
    refs.DelayBox, delayRow = W.makeNumberRow(panel, "Delay", "Delay", "0", labelWidth, 2)
    local durationRow
    refs.DurationBox, durationRow = W.makeNumberRow(panel, "Dur", "Duration", "0", labelWidth, 3)

    -- One row, set apart by a divider and spaced by ACTION_GAP: an action, a mode and a
    -- state.
    local divider = W.makeDivider(panel, 4)
    local function toggleSlot()
        return LAYOUT.ToggleWidth + TOGGLE_LEAD
    end
    local buttonRow = Instance.new("Frame")
    buttonRow.Name = "ButtonRow"
    buttonRow.BackgroundTransparency = 1
    W.lay(buttonRow, "Size", function()
        return UDim2.new(1, 0, 0, LAYOUT.Row)
    end)
    buttonRow.LayoutOrder = 5
    buttonRow.Parent = panel
    W.addListLayout(buttonRow, ACTION_GAP, Enum.FillDirection.Horizontal)

    refs.EmitButton = W.makeActionButton(buttonRow, "EmitButton", "Emit", 0)
    W.lay(refs.EmitButton, "Size", function()
        return UDim2.new(1, -(LAYOUT.Row + toggleSlot() + ACTION_GAP * 2), 1, 0)
    end)

    local autoEmit = Instance.new("ImageButton")
    autoEmit.Name = "AutoEmitButton"
    autoEmit.BackgroundColor3 = T.BlobBg
    autoEmit.BackgroundTransparency = T.BlobAlpha
    autoEmit.BorderSizePixel = 0
    autoEmit.Image = "rbxassetid://84619708295584"
    autoEmit.ImageColor3 = T.MutedGold
    autoEmit.ScaleType = Enum.ScaleType.Fit
    W.lay(autoEmit, "Size", function()
        return UDim2.new(0, LAYOUT.Row, 1, 0)
    end)
    autoEmit.LayoutOrder = 1
    autoEmit.Parent = buttonRow
    W.addCorner(autoEmit)
    W.addStroke(autoEmit)
    table.insert(W.getThemed().blobs, autoEmit)
    refs.AutoEmitButton = autoEmit
    wireAutoEmitIcon(refs, autoEmit)

    local enableSlot = Instance.new("Frame")
    enableSlot.Name = "EnableWrap"
    enableSlot.BackgroundTransparency = 1
    W.lay(enableSlot, "Size", function()
        return UDim2.new(0, toggleSlot(), 1, 0)
    end)
    enableSlot.LayoutOrder = 2
    enableSlot.Parent = buttonRow
    refs.ToggleEnableButton = W.makeToggle("ToggleEnable", enableSlot, true)
    refs.ToggleEnableButton.AnchorPoint = Vector2.new(1, 0.5)
    refs.ToggleEnableButton.Position = UDim2.new(1, 0, 0.5, 0)

    W.addCollapseButton(bar.header, { emitRow, delayRow, durationRow, divider, buttonRow }, {
        arrowPos = function()
            return UDim2.new(1, -LAYOUT.IconSlot, 0, 0)
        end
    })

    buildTransformRow(hud, screenGui, refs)
    W.makeDraggable(hud, bar.dragHandle)
    refs.HUD = hud
    refs.HUDPanel = panel
    return refs
end

return function(screenGui)
    if C.MODE.Structure.Classic then
        return buildClassic(screenGui)
    end
    return buildModern(screenGui)
end
