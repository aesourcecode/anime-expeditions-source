--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    InventoryLayout/BottomRow  -  the Inventory's bottom row outside Classic: a round filter button,
    the search bar with its result count, and in local lists a round add button.
      BottomRow.build(content, refs, metrics, skin) -> row, setTabsShown(shown), closeMenus()
    The filter popover holds the filter tabs (All / Static / Flipbook / Favs / Recent; hidden through
    setTabsShown) over the option list InventoryWiring fills, and follows that list's Visible.
    The add button's menu (refs.InvToolbar) holds Import Selected, the import options, Upload and
    Dissect; the wiring shows the ones a list has. Both open upward as children of their button, so
    they follow it when the row reflows.
]]

local C = require(script.Parent.Parent.Constants)
local W = require(script.Parent.Parent.Widgets)
local TypeScale = require(script.Parent.Parent.TypeScale)
local T = C.T
local LAYOUT = C.LAYOUT

local GAP = 8
local MENU_Z = 20
-- Gap between a round button and the popover above it.
local POPOVER_LIFT = 6
-- Bars of the filter icon, widest first.
local FILTER_BARS = { 12, 8, 4 }

local BottomRow = {}

-- A Metrics.live value as a function, for a size that follows the text size (Relayout).
local function metric(metrics, key)
    return function()
        return metrics[key]
    end
end

-- size: a function that follows the layout.
local function makeCircle(row, name, size, order)
    local button = Instance.new("TextButton")
    button.Name = name
    button.Text = ""
    button.BackgroundColor3 = T.BlobBg
    button.BackgroundTransparency = T.BlobAlpha
    button.BorderSizePixel = 0
    W.lay(button, "Size", function()
        return UDim2.new(0, size(), 0, size())
    end)
    button.LayoutOrder = order
    button.Parent = row
    W.addCorner(button, UDim.new(1, 0))
    W.addStroke(button)
    table.insert(W.getThemed().blobs, button)
    W.wireFieldStates(button)
    return button
end

local function buildFilter(row, refs, metrics, skin)
    local button = makeCircle(row, "FilterBtn", metric(metrics, "Circle"), 1)
    refs.InvFilterBtn = button

    -- Three bars narrowing downward, drawn: the plugin has no icon images.
    local lines = {}
    for index, width in ipairs(FILTER_BARS) do
        local line = Instance.new("Frame")
        line.Name = "Bar" .. index
        line.BorderSizePixel = 0
        line.AnchorPoint = Vector2.new(0.5, 0.5)
        line.Position = UDim2.new(0.5, 0, 0.5, (index - 2) * 4)
        line.Size = UDim2.new(0, width, 0, 2)
        line.Parent = button
        W.addCorner(line, UDim.new(1, 0))
        lines[index] = line
    end
    skin.setFilterButton(button, lines)

    local popover = W.makeMenu(button, "FilterPopover", metric(metrics, "FilterMenu"))
    popover.Active = true
    popover.AnchorPoint = Vector2.new(0, 1)
    popover.Position = UDim2.new(0, 0, 0, -POPOVER_LIFT)
    popover.ZIndex = MENU_Z

    local tabs = Instance.new("Frame")
    tabs.Name = "Tabs"
    tabs.BorderSizePixel = 0
    W.lay(tabs, "Size", function()
        return UDim2.new(1, 0, 0, metrics.TabRow)
    end)
    tabs.LayoutOrder = 0
    W.paint(tabs, "BackgroundColor3", "Panel")
    tabs.Parent = popover
    W.addCorner(tabs)
    W.addPadding(tabs, 2, 2, 2, 2)
    W.addListLayout(tabs, 2, Enum.FillDirection.Horizontal)
    refs.TabAll = skin.addTab(tabs, "TabAll", "All", 0)
    refs.TabStatic = skin.addTab(tabs, "TabStatic", "Static", 1)
    refs.TabFlipbook = skin.addTab(tabs, "TabFlipbook", "Flipbook", 2)
    refs.TabFavourites = skin.addTab(tabs, "TabFavourites", "\u{2605} Favs", 3)
    refs.TabRecents = skin.addTab(tabs, "TabRecents", "Recent", 4)
    skin.setActiveTab(refs.TabAll)

    -- As tall as its options up to metrics.MenuMax, then it scrolls.
    local options = Instance.new("ScrollingFrame")
    options.Name = "FilterDropdown"
    options.BackgroundTransparency = 1
    options.BorderSizePixel = 0
    options.Size = UDim2.new(1, 0, 0, 0)
    options.CanvasSize = UDim2.new(0, 0, 0, 0)
    options.AutomaticCanvasSize = Enum.AutomaticSize.Y
    options.ScrollBarThickness = 3
    options.ScrollBarImageColor3 = T.ScrollBar
    options.LayoutOrder = 1
    options.Visible = false
    options.Parent = popover
    W.addListLayout(options, 2)
    table.insert(W.getThemed().scrollbars, options)
    refs.InvFilterDropdown = options

    local function fitToOptions()
        local optionStep = LAYOUT.Row - 4 + 2
        local count = 0
        for _, child in ipairs(options:GetChildren()) do
            if child:IsA("TextButton") then
                count += 1
            end
        end
        options.Size = UDim2.new(1, 0, 0, math.min(count * optionStep, metrics.MenuMax))
    end
    options.ChildAdded:Connect(fitToOptions)
    options.ChildRemoved:Connect(fitToOptions)
    options:GetPropertyChangedSignal("Visible"):Connect(function()
        popover.Visible = options.Visible
    end)

    return function(shown)
        tabs.Visible = shown
    end
end

local function buildSearch(row, refs, metrics)
    local box, field = W.makeSearchField(row, "Search", "Search...")
    field.Name = "Search"
    W.lay(field, "Size", function()
        return UDim2.new(0, 80, 0, LAYOUT.Search)
    end)
    field.LayoutOrder = 2
    W.lay(box, "Size", function()
        return UDim2.new(1, -(LAYOUT.FieldPad * 2 + metrics.SearchCount), 1, 0)
    end)
    local flex = Instance.new("UIFlexItem")
    flex.FlexMode = Enum.UIFlexMode.Fill
    flex.Parent = field
    refs.InvSearch = box

    local count = Instance.new("TextLabel")
    count.Name = "ResultCount"
    count.BackgroundTransparency = 1
    count.Text = ""
    count.TextXAlignment = Enum.TextXAlignment.Right
    count.AnchorPoint = Vector2.new(1, 0)
    W.layProps(count, function()
        return { Position = UDim2.new(1, -LAYOUT.FieldPad, 0, 0), Size = UDim2.new(0, metrics.SearchCount, 1, 0) }
    end)
    TypeScale.style(count, "Caption")
    W.paint(count, "TextColor3", "TextSecondary")
    count.Parent = field
    refs.InvResultCount = count
end

local function buildAdd(row, refs, metrics)
    local button = makeCircle(row, "Toolbar", metric(metrics, "Circle"), 3)
    button.Text = "+"
    button.Visible = false
    TypeScale.style(button, "Group")
    W.paint(button, "TextColor3", "TextHeading")
    refs.InvToolbar = button

    local menu = W.makeMenu(button, "AddMenu", metric(metrics, "AddMenu"))
    menu.Active = true
    menu.AnchorPoint = Vector2.new(1, 1)
    menu.Position = UDim2.new(1, 0, 0, -POPOVER_LIFT)
    menu.ZIndex = MENU_Z

    refs.InvToolImport = W.makeMenuItem(menu, "Import", "Import Selected", 0)
    refs.InvImportArrow = W.makeMenuItem(menu, "ImportArrow", "Import options \u{25BC}", 1)

    -- Opened by the item above (InventoryWiring toggles its Visible); the options tick in
    -- place.
    local options = Instance.new("Frame")
    options.Name = "ImportDropdown"
    options.BackgroundTransparency = 1
    options.AutomaticSize = Enum.AutomaticSize.Y
    options.Size = UDim2.new(1, 0, 0, 0)
    options.LayoutOrder = 2
    options.Visible = false
    options.Parent = menu
    W.addListLayout(options, 2)
    W.addPadding(options, 12, 0, 0, 0)
    refs.InvImportDropdown = options
    refs.InvOptBundle = W.makeMenuItem(options, "Bundle", "\u{2610} Bundle (import as one)", 0)
    refs.InvOptPaths = W.makeMenuItem(options, "Paths", "\u{2610} Paths (save locations)", 1)

    refs.InvToolUpload = W.makeMenuItem(menu, "Upload", "Upload", 3)
    refs.InvToolDissect = W.makeMenuItem(menu, "Dissect", "Dissect", 4)

    button.Activated:Connect(function()
        menu.Visible = not menu.Visible
    end)
    local function close()
        menu.Visible = false
    end
    -- An action closes the menu; the wiring's own handlers do the work.
    for _, action in ipairs({ refs.InvToolImport, refs.InvToolUpload, refs.InvToolDissect }) do
        action.Activated:Connect(close)
    end
    return close
end

function BottomRow.build(content, refs, metrics, skin)
    local row = Instance.new("Frame")
    row.Name = "BottomRow"
    row.BackgroundTransparency = 1
    row.AnchorPoint = Vector2.new(0, 1)
    row.Position = UDim2.new(0, 0, 1, 0)
    W.lay(row, "Size", function()
        return UDim2.new(1, 0, 0, LAYOUT.Search)
    end)
    -- Its popovers open upward over the grid and whatever is docked above the row.
    row.ZIndex = 10
    row.Parent = content
    local list = W.addListLayout(row, GAP, Enum.FillDirection.Horizontal)
    list.VerticalAlignment = Enum.VerticalAlignment.Center

    local setTabsShown = buildFilter(row, refs, metrics, skin)
    buildSearch(row, refs, metrics)
    local closeAdd = buildAdd(row, refs, metrics)
    return row, setTabsShown, closeAdd
end

return BottomRow
