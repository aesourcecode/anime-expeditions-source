--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ViewCompact: the graph editor as a small window, in the theme modes other than Classic. One frame
    around the plot: the property's name in a band along the top of the plot's surface; under the plot
    undo, redo, the value range, Cancel and Apply. A tab on the frame's top edge holds the Curve |
    Presets switch, the "..." menu (every other tool) and close; Shell draws the frame and the tab.
    Everything that is not a control or the plot moves the window; its edges resize it.
      ViewCompact.prepare(editor)
      ViewCompact.build(screenGui, T, editor) -> refs
      ViewCompact.panelScale(editor) -> 1       drawn at the UI's own scale
      ViewCompact.methods                       layout methods copied onto the editor (Methods)
    refs carry the names the mixins read (the plot, the popovers, undoBtn, pasteBtn, rMinIn ...) and
    refs.view, the handles Methods works through. The chrome uses the shared widgets, so the UI's theme
    registries repaint it; the plot and popovers register in refs.themeRefs for RefreshTheme. The
    plugin setting GraphWindowSize = { width, height } keeps the size. The switch, bottom row and menu
    are caption-sized at any text size, so the plot keeps the room (Metrics).
]]

-- A yield after each require spreads start-up over frames, as GraphEditor/init does.
local buildPlot = require(script.Parent.BuildPlot)
task.wait()
local buildPopups = require(script.Parent.BuildPopups)
task.wait()
local metrics = require(script.Metrics)
local Shell = require(script.Shell)
local Menu = require(script.Menu)
task.wait()
local Presets = require(script.Presets)
task.wait()
local BottomRow = require(script.BottomRow)
task.wait()
local methods = require(script.Methods)
task.wait()
local UIBuilder = script.Parent.Parent.UIBuilder
local UIConstants = require(UIBuilder.Constants)
local W = require(UIBuilder.Widgets)
local TypeScale = require(UIBuilder.TypeScale)
local LAYOUT = UIConstants.LAYOUT

-- Between the plot and the bottom row.
local GAP = 6
-- Between the tab's controls.
local TAB_GAP = 2
-- The name's inset from the plot surface's left edge.
local NAME_INSET = 8
-- The Presets page keeps this far from the plot surface's edges.
local PAGE_INSET = 6
local SIZE_SETTING = "GraphWindowSize"
-- The curve and keypoint layers are clipped this far outside the plot's range, so a
-- keypoint or a flat curve lying on the top or bottom of the range is drawn whole (a
-- keypoint dot's radius).
local PLOT_BLEED = 6
-- Right of the curve: half a time label and a little air, so the last label is not cut.
local PLOT_RIGHT_PAD = 18
-- The shortcuts card is this big where the plot has the room, smaller where it has not.
local HELP_CARD_MARGIN = 8
local HELP_CARD_MOST = Vector2.new(300, 230)

local ViewCompact = {}
ViewCompact.methods = methods

function ViewCompact.prepare(editor)
    editor._plotSunken = true
end

function ViewCompact.panelScale()
    return 1
end

-- The size the window was left at, never under the smallest it resizes to.
local function openingSize(editor)
    local saved = nil
    if editor._plugin then
        pcall(function()
            saved = editor._plugin:GetSetting(SIZE_SETTING)
        end)
    end
    if type(saved) == "table" and tonumber(saved[1]) and tonumber(saved[2]) then
        return math.max(saved[1], metrics.MinWidth), math.max(saved[2], metrics.MinHeight)
    end
    return metrics.Width, metrics.Height
end

-- The rows of the "..." menu. Returns the refs the mixins read and the view's handles on
-- them.
local function fillMenu(menu, editor, showCurve)
    -- A tool acts on the curve: the Curve page comes forward, and the menu shuts unless
    -- it is a toggle, whose tick is the feedback.
    local function onUse(item, keepOpen, action)
        item.Activated:Connect(function()
            if not keepOpen then
                menu.close()
            end
            showCurve()
            action()
        end)
    end

    local copy, paste = menu.addPair("Copy", "Copy", "Paste", "Paste")
    onUse(copy, false, function()
        editor:_copyToClipboard()
    end)
    onUse(paste, false, function()
        editor:_pasteFromClipboard()
    end)
    local invert, fit = menu.addPair("Invert", "Invert", "Fit", "Fit range")
    onUse(invert, false, function()
        editor:_invertGraph()
    end)
    onUse(fit, false, function()
        editor:_adaptRange(false)
        editor:_redraw()
    end)
    local simplify, code = menu.addPair("Simplify", "Simplify...", "Code", "Code...")
    onUse(simplify, false, function()
        editor:_toggleSimplifyPanel()
    end)
    onUse(code, false, function()
        editor:_openCodePopup()
    end)
    menu.addDivider()

    local envelope = menu.addTick("Envelope", "Envelope")
    onUse(envelope, true, function()
        editor:_toggleEnvelope()
    end)
    local handles = menu.addTick("Handles", "Bezier handles")
    onUse(handles, true, function()
        editor:_toggleHandles()
    end)
    local mirror = menu.addTick("Mirror", "Mirror handles")
    onUse(mirror, true, function()
        editor:_toggleSync()
    end)
    local segments, segmentsRow = menu.addNumber("Segments", "Segments", "19")
    segments.FocusLost:Connect(function()
        editor:_onSegmentsIn()
    end)
    local envelopeAdd = menu.addNumber("EnvelopeAdd", "Add to envelope", "")
    envelopeAdd.PlaceholderText = "+"
    envelopeAdd.FocusLost:Connect(function()
        editor:_onAddEnvelope()
    end)
    menu.addDivider()

    onUse(menu.addItem("Revert", "Revert to saved"), false, function()
        editor:_reload()
    end)
    onUse(menu.addItem("Shortcuts", "Shortcuts"), false, function()
        editor:_toggleHelp()
    end)

    return {
        pasteBtn = paste,
        segIn = segments,
        envAddIn = envelopeAdd
    }, {
        ticks = { envelope = envelope, handles = handles, mirror = mirror },
        segmentsRow = segmentsRow
    }
end

-- The tab's controls, right to left: close, the "..." menu button, the Curve | Presets
-- switch. The grip dots keep the tab's left end.
local function buildTabControls(tab)
    -- slots: how many icon slots stand between the button and the tab's right padding.
    local function makeGlyphButton(name, glyph, slots)
        local button = Instance.new("TextButton")
        button.Name = name
        button.BackgroundTransparency = 1
        button.Text = glyph
        button.AnchorPoint = Vector2.new(1, 0)
        W.layProps(button, function()
            return {
                Position = UDim2.new(1, -(metrics.TabPad + LAYOUT.IconSlot * slots), 0, 0),
                Size = UDim2.new(0, LAYOUT.IconSlot, 1, 0)
            }
        end)
        button.ZIndex = 3
        TypeScale.style(button, "Glyph")
        W.paint(button, "TextColor3", "TextSecondary")
        button.Parent = tab
        return button
    end

    local close = makeGlyphButton("Close", "\u{00D7}", 0)
    local more = makeGlyphButton("More", "\u{22EF}", 1)

    local switch = W.makeSegmentStrip(tab, "View")
    switch.AnchorPoint = Vector2.new(1, 0.5)
    W.lay(switch, "Position", function()
        return UDim2.new(1, -(metrics.TabPad + LAYOUT.IconSlot * 2 + TAB_GAP), 0.5, 0)
    end)
    switch.Size = UDim2.new(0, metrics.Switch - TAB_GAP, 0, metrics.SwitchHeight)
    switch.ZIndex = 3
    -- A quiet switch: the lit page is a faint tint, not a block of accent.
    local curveTab = W.makeSegment(switch, "Curve", "Curve", 1, { fill = true, soft = true })
    local presetsTab = W.makeSegment(switch, "Presets", "Presets", 2, { fill = true, soft = true })
    TypeScale.style(curveTab, "Caption")
    TypeScale.style(presetsTab, "Caption")

    return { close = close, more = more, curveTab = curveTab, presetsTab = presetsTab }
end

-- The band along the top of the plot's surface: the property's name, and over it a handle
-- the window is moved by. The band is outside the plot proper, so a press on it is not
-- plot input. Returns the name label and the handle.
local function buildNameBand(header)
    local name = Instance.new("TextLabel")
    name.Name = "Title"
    name.BackgroundTransparency = 1
    name.Text = ""
    name.TextXAlignment = Enum.TextXAlignment.Left
    name.TextTruncate = Enum.TextTruncate.AtEnd
    name.Position = UDim2.new(0, NAME_INSET, 0, 0)
    name.Size = UDim2.new(1, -NAME_INSET * 2, 1, 0)
    name.ZIndex = 2
    TypeScale.style(name, "Caption")
    W.paint(name, "TextColor3", "TextPrimary")
    name.Parent = header

    local handle = Instance.new("TextButton")
    handle.Name = "DragHandle"
    handle.BackgroundTransparency = 1
    handle.Text = ""
    handle.Size = UDim2.new(1, 0, 1, 0)
    handle.ZIndex = 3
    handle.Parent = header
    return name, handle
end

function ViewCompact.build(screenGui, T, editor)
    local pad = metrics.FramePad

    local themeRefs = { panels = {}, blobs = {}, strokes = {}, scrollbars = {}, colored = {} }
    local track = {
        blob = function(instance)
            table.insert(themeRefs.blobs, instance)
        end,
        stroke = function(instance)
            table.insert(themeRefs.strokes, instance)
        end,
        scrollbar = function(instance)
            table.insert(themeRefs.scrollbars, instance)
        end,
        color = function(instance, property, colorKey)
            table.insert(themeRefs.colored, { instance, property, colorKey })
        end
    }

    local width, height = openingSize(editor)
    local shell = Shell.build(screenGui, metrics, width, height)
    local panel, body, content = shell.panel, shell.body, shell.content
    local grips = shell.grips

    local controls = buildTabControls(shell.tab)
    controls.close.Activated:Connect(function()
        editor:Close()
    end)
    local menu = Menu.new(screenGui, controls.more, metrics, editor._conns)
    local curveTab, presetsTab = controls.curveTab, controls.presetsTab

    -- The plot's surface fills the frame down to the bottom row; its top band carries the
    -- name.
    local belowPlot = metrics.BottomRow + GAP
    local plot = buildPlot(content, T, track, {
        position = UDim2.new(0, 0, 0, 0),
        size = UDim2.new(1, 0, 1, -belowPlot),
        sunken = true,
        bleed = PLOT_BLEED,
        header = metrics.Header,
        rightPad = PLOT_RIGHT_PAD
    })
    local name, nameGrip = buildNameBand(plot.plotHeader)
    table.insert(grips, nameGrip)

    local gapGrip = Instance.new("TextButton")
    gapGrip.Name = "GripGap"
    gapGrip.BackgroundTransparency = 1
    gapGrip.Text = ""
    gapGrip.AutoButtonColor = false
    gapGrip.Position = UDim2.new(0, 0, 1, -belowPlot)
    gapGrip.Size = UDim2.new(1, 0, 0, GAP)
    gapGrip.Parent = content
    table.insert(grips, gapGrip)

    -- One page shows at a time, under the name. Coming back to the curve redraws it;
    -- leaving it shuts the keypoint edit panel, which would otherwise hang over the
    -- tiles.
    local page = nil
    local onCurve = true
    local function showTab(tabName)
        onCurve = tabName ~= "presets"
        plot.graphFrame.Visible = onCurve
        page.Visible = not onCurve
        W.paintSegment(curveTab, onCurve)
        W.paintSegment(presetsTab, not onCurve)
        if onCurve then
            editor:_layoutGraph()
        else
            editor:_hideEditPanel()
        end
    end

    page = Presets.build(plot.plotSurface, metrics, T, function(index)
        editor:_applyPreset(index)
        showTab("curve")
    end)
    page.Position = UDim2.new(0, PAGE_INSET, 0, metrics.Header)
    page.Size = UDim2.new(1, -PAGE_INSET * 2, 1, -(metrics.Header + PAGE_INSET))
    curveTab.Activated:Connect(function()
        showTab("curve")
    end)
    presetsTab.Activated:Connect(function()
        showTab("presets")
    end)
    W.paintSegment(curveTab, true)

    local rowRefs, _, rowGrip = BottomRow.build(content, editor, metrics, T, track)
    table.insert(grips, rowGrip)
    W.makeDraggable(panel, grips)

    -- The popovers are children of the body, so they can lie over any of it.
    local popups = buildPopups(body, T, editor, track, {
        helpPosition = UDim2.new(0, pad, 0, pad),
        helpSize = UDim2.new(1, -pad * 2, 1, -(pad * 2 + belowPlot)),
        simplifyPosition = UDim2.new(1, -pad, 1, -(pad + belowPlot))
    })
    popups.simpPanel.AnchorPoint = Vector2.new(1, 1)
    popups.helpCard.Size = UDim2.new(1, -HELP_CARD_MARGIN * 2, 1, -HELP_CARD_MARGIN * 2)
    local cardLimit = Instance.new("UISizeConstraint")
    cardLimit.MaxSize = HELP_CARD_MOST
    cardLimit.Parent = popups.helpCard

    local menuRefs, menuHandles = fillMenu(menu, editor, function()
        if not onCurve then
            showTab("curve")
        end
    end)

    -- The curve is drawn in pixels: a new size needs a redraw, once per frame of the
    -- drag.
    local redrawQueued = false
    panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        if redrawQueued or not panel.Visible then
            return
        end
        redrawQueued = true
        task.defer(function()
            redrawQueued = false
            if panel.Visible then
                editor:_layoutGraph()
            end
        end)
    end)
    -- The menu hangs from the "..." button: it does not follow a window that moves.
    panel:GetPropertyChangedSignal("Position"):Connect(menu.close)

    local function saveSize()
        if not editor._plugin then
            return
        end
        local size = panel.Size
        pcall(function()
            editor._plugin:SetSetting(SIZE_SETTING, { size.X.Offset, size.Y.Offset })
        end)
    end

    local refs = {
        themeRefs = themeRefs,
        panel = panel,
        title = name,
        view = {
            menu = menu,
            showTab = showTab,
            onCurveTab = function()
                return onCurve
            end,
            ticks = menuHandles.ticks,
            segmentsRow = menuHandles.segmentsRow,
            saveSize = saveSize,
            smoothSlider = rowRefs.smoothSlider
        }
    }
    for _, group in ipairs({ plot, popups, rowRefs, menuRefs }) do
        for key, value in pairs(group) do
            refs[key] = value
        end
    end
    return refs
end

return ViewCompact
