--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    InventoryLayout  -  the Inventory panel. Classic builds InventoryPanel; the other modes build one
    panel: a title bar with the Library / Local switch, the lists as tabs, an image-only tile grid, and
    a bottom row (filter button, search bar, add button in local lists). The multi-select strip and
    the selected tile's details dock between the grid and that row.
      InventoryLayout.build(screenGui) -> refs
    Refs keep the names InventoryWiring reads in both cases. refs.InvSkin exists outside Classic only:
    the wiring makes tiles, list tabs, menu options and tab states through it, so their geometry lives
    here (Metrics, Skin). refs.InvHome is the panel's place after Reset Layout.
]]

local C = require(script.Parent.Constants)
local W = require(script.Parent.Widgets)
local InventoryPanel = require(script.Parent.InventoryPanel)
local MiniSlider = require(script.Parent.MiniSlider)
local TypeScale = require(script.Parent.TypeScale)
local Metrics = require(script.Metrics)
local BottomRow = require(script.BottomRow)
local Bars = require(script.Bars)
local Skin = require(script.Skin)
local T = C.T
local LAYOUT = C.LAYOUT

-- Between the stacked parts of the panel.
local GAP = 8
-- Room inside the grid for the selection ring of the first row and column.
local RING_ROOM = 2
local SCROLLBAR = 4
local TOOLTIP_HEIGHT = 18
local SLIDER_HEIGHT = 16
local SIZE_LABEL = 36
local MENU_Z = 20

local InventoryLayout = {}

-- The title bar's "more" menu: Export / Import and the size slider; returns a function
-- that closes it.
local function buildMoreMenu(bar, refs, metrics)
    local themed = W.getThemed()

    local more = Instance.new("TextButton")
    more.Name = "More"
    more.BackgroundTransparency = 1
    more.Text = "\u{22EF}"
    W.layProps(more, function()
        local slot = LAYOUT.IconSlot
        return { Position = UDim2.new(1, -slot * 2, 0, 0), Size = UDim2.new(0, slot, 1, 0) }
    end)
    more.ZIndex = 3
    TypeScale.style(more, "Glyph")
    W.paint(more, "TextColor3", "TextSecondary")
    more.Parent = bar.header

    local menu = W.makeMenu(more, "MoreMenu", function()
        return metrics.MoreMenu
    end)
    menu.Active = true
    W.lay(menu, "Position", function()
        return UDim2.new(1, -metrics.MoreMenu, 1, 0)
    end)
    menu.ZIndex = MENU_Z
    refs.InvExportImportBtn = W.makeMenuItem(menu, "ExportImport", "Export / Import", 0)

    local sizeRow = Instance.new("Frame")
    sizeRow.Name = "SizeRow"
    sizeRow.BackgroundTransparency = 1
    W.lay(sizeRow, "Size", function()
        return UDim2.new(1, 0, 0, LAYOUT.Row - 4)
    end)
    sizeRow.LayoutOrder = 1
    sizeRow.Parent = menu
    W.addPadding(sizeRow, 8, 8, 0, 0)

    local sizeLabel = Instance.new("TextLabel")
    sizeLabel.Name = "SizeLabel"
    sizeLabel.BackgroundTransparency = 1
    sizeLabel.Text = "Size"
    sizeLabel.TextXAlignment = Enum.TextXAlignment.Left
    sizeLabel.Size = UDim2.new(0, SIZE_LABEL, 1, 0)
    TypeScale.style(sizeLabel, "Caption")
    W.paint(sizeLabel, "TextColor3", "TextSecondary")
    sizeLabel.Parent = sizeRow

    local slider = MiniSlider.new(sizeRow, T, {
        name = "Scale",
        min = 0.3,
        max = 1.5,
        default = 1,
        width = metrics.MoreMenu - SIZE_LABEL - 24,
        height = SLIDER_HEIGHT,
        zIndex = MENU_Z + 1
    })
    W.lay(slider.frame, "Size", function()
        return UDim2.new(0, metrics.MoreMenu - SIZE_LABEL - 24, 0, SLIDER_HEIGHT)
    end)
    slider.frame.AnchorPoint = Vector2.new(0, 0.5)
    slider.frame.Position = UDim2.new(0, SIZE_LABEL, 0.5, 0)
    table.insert(themed.blobs, slider.track)
    table.insert(themed.fills, slider.fill)
    for _, connection in ipairs(slider.conns) do
        table.insert(W.getUISConnections(), connection)
    end
    refs.InvScaleSlider = slider

    local function close()
        menu.Visible = false
    end
    more.Activated:Connect(function()
        menu.Visible = not menu.Visible
    end)
    refs.InvExportImportBtn.Activated:Connect(close)
    return close
end

-- The tile grid (InventoryWiring/Grid virtualizes it and sets the canvas) and its
-- loading, empty and error state.
local function buildGrid(content, refs)
    local grid = Instance.new("ScrollingFrame")
    grid.Name = "Grid"
    grid.BackgroundTransparency = 1
    grid.BorderSizePixel = 0
    grid.CanvasSize = UDim2.new(0, 0, 0, 0)
    grid.ScrollBarThickness = SCROLLBAR
    grid.ScrollBarImageColor3 = T.ScrollBar
    grid.ClipsDescendants = true
    grid.Parent = content
    W.addPadding(grid, RING_ROOM, 0, RING_ROOM, 0)
    table.insert(W.getThemed().scrollbars, grid)
    refs.InvGrid = grid

    local state = Instance.new("Frame")
    state.Name = "LoadingState"
    state.BackgroundTransparency = 1
    state.Position = UDim2.new(0, 0, 0.3, 0)
    W.lay(state, "Size", function()
        return UDim2.new(1, 0, 0, LAYOUT.Row * 3 + 8)
    end)
    state.Parent = grid
    refs.InvLoadingFrame = state

    local message = Instance.new("TextLabel")
    message.Name = "LoadLabel"
    message.BackgroundTransparency = 1
    message.Text = "Loading textures..."
    W.lay(message, "Size", function()
        return UDim2.new(1, 0, 0, LAYOUT.Row)
    end)
    TypeScale.style(message, "Label")
    W.paint(message, "TextColor3", "TextSecondary")
    message.Parent = state
    refs.InvLoadingLabel = message

    local errorLabel = Instance.new("TextLabel")
    errorLabel.Name = "ErrorLabel"
    errorLabel.BackgroundTransparency = 1
    errorLabel.Text = ""
    errorLabel.TextWrapped = true
    W.layProps(errorLabel, function()
        return { Position = UDim2.new(0, 8, 0, LAYOUT.Row), Size = UDim2.new(1, -16, 0, LAYOUT.Row) }
    end)
    errorLabel.Visible = false
    TypeScale.style(errorLabel, "Caption")
    W.paint(errorLabel, "TextColor3", "Red")
    errorLabel.Parent = state
    refs.InvErrorLabel = errorLabel

    local retry = W.makeActionButton(state, "Retry", "Retry", 0)
    retry.AnchorPoint = Vector2.new(0.5, 0)
    W.layProps(retry, function()
        return { Position = UDim2.new(0.5, 0, 0, LAYOUT.Row * 2 + 8), Size = UDim2.new(0, 80, 0, LAYOUT.Row) }
    end)
    retry.Visible = false
    refs.InvRetryBtn = retry
    return grid
end

-- Name of the tile under the cursor; a child of the panel, as Grid.luau places it from
-- its corner.
local function buildTooltip(panel, refs)
    local tooltip = Instance.new("TextLabel")
    tooltip.Name = "Tooltip"
    tooltip.BorderSizePixel = 0
    tooltip.Text = ""
    tooltip.AutomaticSize = Enum.AutomaticSize.X
    tooltip.Size = UDim2.new(0, 0, 0, TOOLTIP_HEIGHT)
    tooltip.ZIndex = 25
    tooltip.Visible = false
    TypeScale.style(tooltip, "Caption")
    W.paint(tooltip, "BackgroundColor3", "Field")
    W.paint(tooltip, "TextColor3", "TextPrimary")
    tooltip.Parent = panel
    W.addCorner(tooltip, UDim.new(0, 4))
    W.addStroke(tooltip)
    W.addPadding(tooltip, 6, 6, 0, 0)
    local limit = Instance.new("UISizeConstraint")
    limit.MaxSize = Vector2.new(280, TOOLTIP_HEIGHT)
    limit.Parent = tooltip
    refs.InvTooltip = tooltip
end

local function buildModern(screenGui)
    local metrics = Metrics.live()
    local refs = {}
    local skin = Skin.new(metrics)
    refs.InvSkin = skin

    -- Room for Columns x Rows tiles: a tile's right gap covers the ring room and the last
    -- column's scrollbar.
    local function gridTop()
        return LAYOUT.TitleBar + metrics.TabRow + GAP
    end
    local function width()
        return metrics.Columns * (metrics.Tile + metrics.TileGap) + LAYOUT.PanelPad * 2
    end
    local function height()
        local cell = metrics.Tile + metrics.TileGap + metrics.TileName
        return gridTop() + metrics.Rows * cell + GAP + LAYOUT.Search + LAYOUT.PanelPad * 2
    end

    local panel = Instance.new("Frame")
    panel.Name = "InventoryPanel"
    panel.BackgroundColor3 = T.PanelBg
    panel.BackgroundTransparency = T.PanelAlpha
    panel.BorderSizePixel = 0
    W.layProps(panel, function()
        return { Position = UDim2.new(0.5, -width() / 2, 0.08, 0), Size = UDim2.new(0, width(), 0, height()) }
    end)
    panel.ClipsDescendants = true
    panel.Active = true
    panel.Visible = false
    panel.Parent = screenGui
    W.addCorner(panel, "Big")
    W.addStroke(panel)
    table.insert(W.getThemed().panels, panel)
    W.attachPanelBackground(panel)
    W.makeResizable(panel, function()
        return metrics.MinWidth
    end, function()
        return metrics.MinHeight
    end)
    -- Its grid scrolls, so it gives way to a panel opened over it (PanelPush).
    W.allowPush(panel, metrics.MinWidth, metrics.MinHeight)
    refs.InventoryPanel = panel
    W.layEach(panel, function()
        refs.InvHome = UDim2.new(0.5, -width() / 2, 0.08, 0)
    end)

    local panelScale = Instance.new("UIScale")
    panelScale.Name = "PanelScale"
    panelScale.Parent = panel
    refs.InvScale = panelScale

    -- Everything but the tooltip and dialogs sits inside the padding; the panel has no
    -- UIPadding, so what the wiring places from its corner needs no offset.
    local content = Instance.new("Frame")
    content.Name = "Content"
    content.BackgroundTransparency = 1
    W.layProps(content, function()
        local pad = LAYOUT.PanelPad
        return { Position = UDim2.new(0, pad, 0, pad), Size = UDim2.new(1, -pad * 2, 1, -pad * 2) }
    end)
    content.Parent = panel

    local bar = W.makeTitleBar(content, "Inventory", 0)
    W.lay(bar.title, "Size", function()
        return UDim2.new(0, metrics.Title, 1, 0)
    end)
    -- Its menu drops over the tabs and the grid.
    bar.header.Parent.ZIndex = 10
    refs.InventoryClose = bar.close
    W.makeDraggable(panel, bar.dragHandle)
    local closeMore = buildMoreMenu(bar, refs, metrics)

    -- Two segmented strips Skin.buildLists fills: the Library / Local switch and the list
    -- tabs.
    local groupSwitch = W.makeSegmentStrip(bar.header, "Groups")
    groupSwitch.AutomaticSize = Enum.AutomaticSize.X
    groupSwitch.AnchorPoint = Vector2.new(1, 0.5)
    W.layProps(groupSwitch, function()
        return {
            Position = UDim2.new(1, -(LAYOUT.IconSlot * 2 + GAP), 0.5, 0),
            Size = UDim2.new(0, 0, 0, LAYOUT.TitleBar - 8)
        }
    end)
    groupSwitch.ZIndex = 3

    local listTabs = W.makeSegmentStrip(content, "Lists")
    W.layProps(listTabs, function()
        return { Position = UDim2.new(0, 0, 0, LAYOUT.TitleBar), Size = UDim2.new(1, 0, 0, metrics.TabRow) }
    end)
    skin.setListHosts(groupSwitch, listTabs)

    local grid = buildGrid(content, refs)
    buildTooltip(panel, refs)
    local _, setTabsShown, closeAdd = BottomRow.build(content, refs, metrics, skin)
    local selection = Bars.buildSelection(content, metrics)
    skin.selection = selection
    local detail = Bars.buildDetail(content, refs, metrics)

    -- From the bottom up: the bottom row, the details card, the multi-select strip; the
    -- grid takes the rest.
    local function layoutBody()
        local docked = LAYOUT.Search + GAP
        detail.Position = UDim2.new(0, 0, 1, -docked)
        if detail.Visible then
            docked += Bars.detailHeight(metrics) + GAP
        end
        selection.frame.Position = UDim2.new(0, 0, 1, -docked)
        if selection.frame.Visible then
            docked += Bars.selectionHeight() + GAP
        end
        local top = gridTop()
        grid.Position = UDim2.new(0, 0, 0, top)
        grid.Size = UDim2.new(1, 0, 1, -(top + docked))
    end
    selection.frame:GetPropertyChangedSignal("Visible"):Connect(layoutBody)
    detail:GetPropertyChangedSignal("Visible"):Connect(layoutBody)
    W.layEach(grid, layoutBody)

    function skin.layout(showTabs)
        setTabsShown(showTabs)
    end

    panel:GetPropertyChangedSignal("Visible"):Connect(function()
        if not panel.Visible then
            closeMore()
            closeAdd()
        end
    end)

    InventoryPanel.buildDialogs(screenGui, panel, refs)
    return refs
end

function InventoryLayout.build(screenGui)
    if C.MODE.Structure.Classic then
        return InventoryPanel.build(screenGui)
    end
    return buildModern(screenGui)
end

return InventoryLayout
