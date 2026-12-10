--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    PropertiesShell  -  the Properties panel's frame around its list: padding, title bar, close
    button, search field and the scrolling list. Classic builds a boxed header; other modes a title
    bar that spans the panel.
    PropertiesShell.build(W, panel) -> { header, closeButton, searchWrap, searchBox, scroll, top,
      collapsedHeight, arrowPosition, scrollbar }
      header           where the tabs view and the collapse arrow add their controls
      top              y of the search field, where the tabs view starts (a number or a function)
      collapsedHeight  panel height collapsed to its title bar
      scrollbar        { thickness, gap } of the list outside Classic (nil in Classic); the tabs view
                       uses the same so both stand clear of the bar
]]

local C = require(script.Parent.Constants)
local TypeScale = require(script.Parent.TypeScale)
local T = C.T
local LAYOUT = C.LAYOUT

local PropertiesShell = {}

-- Outside the Classic mode: the scrollbar's thickness, and the gap between it and the
-- rows.
local SCROLLBAR = 3
local SCROLLBAR_GAP = 4

-- inset: a number that stays, or a function that follows the layout.
local function makeSearchBox(W, searchWrap, inset)
    local searchBox = Instance.new("TextBox")
    searchBox.Name = "SearchBox"
    searchBox.BackgroundTransparency = 1
    searchBox.Text = ""
    searchBox.PlaceholderText = "Search properties..."
    searchBox.TextColor3 = T.BrightGold
    searchBox.PlaceholderColor3 = T.DarkGold
    searchBox.TextXAlignment = Enum.TextXAlignment.Left
    searchBox.ClearTextOnFocus = false
    W.layProps(searchBox, function()
        local pad = type(inset) == "function" and inset() or inset
        return { Position = UDim2.new(0, pad, 0, 0), Size = UDim2.new(1, -pad * 2, 1, 0) }
    end)
    searchBox.BorderSizePixel = 0
    searchBox.Parent = searchWrap
    W.wireFieldStates(searchWrap, searchBox)
    return searchBox
end

local function makeScroll(W, panel, top, thickness, gap)
    local scroll = Instance.new("ScrollingFrame")
    scroll.Name = "Content"
    scroll.BackgroundTransparency = 1
    scroll.Position = UDim2.new(0, 0, 0, top)
    scroll.Size = UDim2.new(1, 0, 1, -top)
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.ScrollBarThickness = thickness
    scroll.ScrollBarImageColor3 = T.ScrollBar
    scroll.BorderSizePixel = 0
    scroll.Parent = panel
    table.insert(W.getThemed().scrollbars, scroll)
    W.addListLayout(scroll, gap)
    return scroll
end

local function makeDragHandle(W, panel, header)
    local dragHandle = Instance.new("TextButton")
    dragHandle.Name = "DragHandle"
    dragHandle.BackgroundTransparency = 1
    dragHandle.Text = ""
    dragHandle.Size = UDim2.new(1, -24, 1, 0)
    dragHandle.ZIndex = 2
    dragHandle.Parent = header
    W.makeDraggable(panel, dragHandle)
end

-- Classic: a boxed header, a search box under it, then the list.
local function buildClassic(W, panel)
    W.addPadding(panel, 6, 6, 6, 6)
    local header = W.makeBlob("Header", panel, UDim2.new(1, 0, 0, 26))

    local title = Instance.new("TextLabel")
    title.Name = "Title"
    title.BackgroundTransparency = 1
    title.Text = "Properties"
    title.TextColor3 = T.Gold
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Size = UDim2.new(1, -24, 1, 0)
    title.Position = UDim2.new(0, 8, 0, 0)
    TypeScale.style(title, "Title")
    title.Parent = header

    local closeButton = Instance.new("TextButton")
    closeButton.Name = "Close"
    closeButton.BackgroundTransparency = 1
    closeButton.Text = "X"
    closeButton.TextColor3 = T.DarkGold
    closeButton.Size = UDim2.new(0, 20, 1, 0)
    closeButton.Position = UDim2.new(1, -22, 0, 0)
    closeButton.ZIndex = 3
    TypeScale.style(closeButton, "Title")
    closeButton.Parent = header
    makeDragHandle(W, panel, header)

    local searchWrap = W.makeBlob("SearchWrap", panel, UDim2.new(1, 0, 0, 20))
    searchWrap.Position = UDim2.new(0, 0, 0, 28)
    local searchBox = makeSearchBox(W, searchWrap, 4)
    TypeScale.style(searchBox, "Caption")

    return {
        header = header,
        closeButton = closeButton,
        searchWrap = searchWrap,
        searchBox = searchBox,
        scroll = makeScroll(W, panel, 52, 3, 4),
        top = 28,
        collapsedHeight = 38,
        arrowPosition = UDim2.new(1, -36, 0, 0)
    }
end

local function buildModern(W, panel)
    W.addPadding(panel, "PanelPad", "PanelPad", "PanelPad", "PanelPad")
    -- Spans the panel edge to edge, above the padded content.
    W.makeTitleFill(panel, "TitleBar")

    -- Header content sits inside the panel padding, so controls keep their offsets from
    -- its edges.
    local header = W.makeTitleHeader(panel)

    local title = Instance.new("TextLabel")
    title.Name = "Title"
    title.BackgroundTransparency = 1
    title.Text = "Properties"
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Size = UDim2.new(1, -100, 1, 0)
    TypeScale.style(title, "Title")
    W.paint(title, "TextColor3", "TextPrimary")
    title.Parent = header

    local closeButton = Instance.new("TextButton")
    closeButton.Name = "Close"
    closeButton.BackgroundTransparency = 1
    closeButton.Text = "\u{00D7}"
    closeButton.Size = UDim2.new(0, 20, 1, 0)
    closeButton.Position = UDim2.new(1, -20, 0, 0)
    closeButton.ZIndex = 3
    TypeScale.style(closeButton, "Glyph")
    W.paint(closeButton, "TextColor3", "TextSecondary")
    closeButton.Parent = header
    makeDragHandle(W, panel, header)

    -- Search, then the list: each starts one panel padding below the element above it.
    local function listTop()
        return LAYOUT.TitleBar + LAYOUT.Search + LAYOUT.PanelPad
    end
    local searchWrap = W.makeBlob("SearchWrap", panel)
    W.layProps(searchWrap, function()
        return { Size = UDim2.new(1, 0, 0, LAYOUT.Search), Position = UDim2.new(0, 0, 0, LAYOUT.TitleBar) }
    end)
    local searchBox = makeSearchBox(W, searchWrap, function()
        return LAYOUT.FieldPad
    end)
    TypeScale.style(searchBox, "Value")

    local scroll = makeScroll(W, panel, 0, SCROLLBAR, "TypeGap")
    -- The list reaches into the panel's right padding by the gap and the bar, and always
    -- keeps the bar's strip: rows stay as wide as the search field and a field's outline
    -- is inside the clip.
    W.layProps(scroll, function()
        return {
            Position = UDim2.new(0, 0, 0, listTop()),
            Size = UDim2.new(1, SCROLLBAR_GAP + SCROLLBAR, 1, -listTop())
        }
    end)
    scroll.VerticalScrollBarInset = Enum.ScrollBarInset.Always
    W.addPadding(scroll, 0, SCROLLBAR_GAP, 0, 0)

    return {
        header = header,
        closeButton = closeButton,
        searchWrap = searchWrap,
        searchBox = searchBox,
        scroll = scroll,
        top = function()
            return LAYOUT.TitleBar
        end,
        collapsedHeight = function()
            return LAYOUT.TitleBar
        end,
        arrowPosition = UDim2.new(1, -28, 0, 0),
        scrollbar = { thickness = SCROLLBAR, gap = SCROLLBAR_GAP }
    }
end

function PropertiesShell.build(W, panel)
    if C.MODE.Structure.Classic then
        return buildClassic(W, panel)
    end
    return buildModern(W, panel)
end

return PropertiesShell
