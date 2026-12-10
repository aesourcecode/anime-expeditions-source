--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    DeckPages  -  the tool deck pages (Resize, Retime, Clipboard, Shifter) laid out for the theme
    modes other than Classic. Each builder fills the page frame WidgetDeck hands in (the area under
    the deck's title bar) and returns the refs its Classic counterpart in ToolPanels returns.
    DeckPages.deckLayout() gives the deck widths and page heights these layouts need.
]]

local C = require(script.Parent.Parent.Constants)
local W = require(script.Parent.Parent.Widgets)
local ToolPanels = require(script.Parent.Parent.ToolPanels)
local PanelSizes = require(script.Parent.Parent.PanelSizes)
local T = C.T
local LAYOUT = C.LAYOUT

local DeckPages = {}

-- W.makeSlider's fixed height.
local SLIDER_HEIGHT = 28

-- Height of a deck whose page stacks `rows` rows plus `extra` pixels of other content.
local function deckHeight(rows, extra)
    local gaps = math.max(rows - 1, 0) * LAYOUT.RowGap
    return LAYOUT.TitleBar + LAYOUT.PanelPad * 2 + rows * LAYOUT.Row + gaps + extra
end

function DeckPages.deckLayout()
    local sizes = PanelSizes.get()
    local sliderBlock = SLIDER_HEIGHT + LAYOUT.RowGap
    return {
        ReWidth = sizes.ReDeck,
        ReMinWidth = sizes.ReDeckMin,
        ToolsWidth = sizes.PropertyToolsDeck,
        ToolsMinWidth = sizes.ReDeck,
        Size = deckHeight(3, sliderBlock),
        Time = deckHeight(2, sliderBlock),
        Clipboard = sizes.PropertyToolsHeight,
        Shifter = sizes.PropertyToolsHeight
    }
end

-- A multiplier slider and the page's switches under it, with Apply / Reset held at the
-- page's bottom edge: a panel dragged shorter than its rows gives up the switches and
-- keeps the buttons.
local function buildScalePage(page, switches)
    local rows = Instance.new("Frame")
    rows.Name = "Rows"
    rows.BackgroundTransparency = 1
    W.lay(rows, "Size", function()
        return UDim2.new(1, 0, 1, -(LAYOUT.Row + LAYOUT.RowGap))
    end)
    rows.ClipsDescendants = true
    rows.Parent = page
    W.addListLayout(rows, "RowGap")

    local slider, input, setValue, getValue = W.makeSlider(rows, 0.5, 2, 1, nil, "%.2fx", true)
    slider.LayoutOrder = 0

    local toggles = {}
    for index, switch in ipairs(switches) do
        toggles[index] = W.makeSwitchRow(rows, switch.name, switch.label, index)
    end

    local buttons, buttonRow = W.makeButtonRow(page, "Buttons", {
        { name = "Ap", text = "Apply" },
        { name = "Rs", text = "Reset", role = "TextSecondary" }
    }, 0)
    buttonRow.AnchorPoint = Vector2.new(0, 1)
    buttonRow.Position = UDim2.new(0, 0, 1, 0)

    return {
        slider = slider,
        input = input,
        setValue = setValue,
        getValue = getValue,
        toggles = toggles,
        apply = buttons[1],
        reset = buttons[2]
    }
end

function DeckPages.buildResize(page)
    local parts = buildScalePage(page, {
        { name = "ResDesc", label = "Include Descendants" },
        { name = "ResShape", label = "Scale Spawn Area" }
    })
    -- A container is nearly always resized together with what is inside it.
    parts.toggles[1]:SetAttribute("IsOn", true)
    return {
        ResizeGetVal = parts.getValue,
        ResizeSetVal = parts.setValue,
        ResizeInput = parts.input,
        ResizeDescToggle = parts.toggles[1],
        ResizeScaleShapeToggle = parts.toggles[2],
        ResizeApply = parts.apply,
        ResizeReset = parts.reset,
        ResizeSlider = parts.slider,
        ResizePanel = page
    }
end

function DeckPages.buildRetime(page)
    local parts = buildScalePage(page, {
        { name = "RetDesc", label = "Include Descendants" }
    })
    parts.toggles[1]:SetAttribute("IsOn", true)
    return {
        RetimeGetVal = parts.getValue,
        RetimeSetVal = parts.setValue,
        RetimeInput = parts.input,
        RetimeDescToggle = parts.toggles[1],
        RetimeApply = parts.apply,
        RetimeReset = parts.reset,
        RetimeSlider = parts.slider,
        RetimePanel = page
    }
end

-- The scrolling property list that fills a page from `top()` down (it follows the
-- layout).
local function makeList(page, top)
    local scroll = Instance.new("ScrollingFrame")
    scroll.Name = "Scroll"
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    W.layProps(scroll, function()
        return { Position = UDim2.new(0, 0, 0, top()), Size = UDim2.new(1, 0, 1, -top()) }
    end)
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.ScrollBarThickness = 4
    scroll.ScrollBarImageColor3 = T.ScrollBar
    scroll.Parent = page
    W.addListLayout(scroll, 2)
    table.insert(W.getThemed().scrollbars, scroll)
    return scroll
end

function DeckPages.buildClipboard(page, TypeRegistry)
    local buttons = W.makeButtonRow(page, "Buttons", {
        { name = "Cp", text = "Copy" },
        { name = "Ps", text = "Paste" }
    }, 0)

    local function top()
        return LAYOUT.Row + LAYOUT.RowGap
    end
    local search, searchField = W.makeSearchField(page, "Search", "Search...")
    W.lay(searchField, "Position", function()
        return UDim2.new(0, 0, 0, top())
    end)

    local scroll = makeList(page, function()
        return top() + LAYOUT.Search + LAYOUT.RowGap
    end)
    local groups = ToolPanels.fillClipboardList(scroll, search, TypeRegistry)
    return {
        ClipCopy = buttons[1],
        ClipPaste = buttons[2],
        ClipSearch = search,
        ClipboardPanel = page,
        ClipboardScroll = scroll,
        ClipboardGroups = groups
    }
end

function DeckPages.buildShifter(page, TypeRegistry)
    local function step()
        return LAYOUT.Row + LAYOUT.RowGap
    end

    local input = W.makeTextField(page, "Shift", "1.0", Enum.TextXAlignment.Center)

    local operations, operationRow = W.makeButtonRow(page, "Operations", {
        { name = "Mul", text = "x" },
        { name = "Div", text = "/" },
        { name = "Add", text = "+" },
        { name = "Sub", text = "-" }
    }, 0)
    W.lay(operationRow, "Position", function()
        return UDim2.new(0, 0, 0, step())
    end)

    local envelope, envelopeRow = W.makeSwitchRow(page, "Env", "Scale Envelope", 0)
    W.lay(envelopeRow, "Position", function()
        return UDim2.new(0, 0, 0, step() * 2)
    end)

    local search, searchField = W.makeSearchField(page, "Search", "Search...")
    W.lay(searchField, "Position", function()
        return UDim2.new(0, 0, 0, step() * 3)
    end)

    local scroll = makeList(page, function()
        return step() * 3 + LAYOUT.Search + LAYOUT.RowGap
    end)
    local groups = ToolPanels.fillShifterList(scroll, search, TypeRegistry)
    return {
        ShiftInput = input,
        ShiftMul = operations[1],
        ShiftDiv = operations[2],
        ShiftAdd = operations[3],
        ShiftSub = operations[4],
        EnvelopeToggle = envelope,
        ShiftSearch = search,
        ShifterPanel = page,
        ShifterScroll = scroll,
        ShifterGroups = groups
    }
end

return DeckPages
