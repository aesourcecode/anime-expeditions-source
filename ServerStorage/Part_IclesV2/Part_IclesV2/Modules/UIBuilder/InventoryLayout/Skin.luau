--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    InventoryLayout/Skin  -  the parts of the Inventory that InventoryWiring makes and repaints at run
    time outside Classic: grid tiles, list tabs, filter tab and menu-option states.
      Skin.new(metrics) -> skin, published as refs.InvSkin (Classic has none; the wiring has its own code)
        skin.metrics                              Metrics.live()
        skin.makeCell(grid, index) -> cell        what Grid.luau pools: wrapper, img, nameLabel,
                                                  highlight, quickInsert, favStar, typeBadge
        skin.setCellHover(cell, hovered)
        skin.setCellBadge(cell, entry)            a flipbook texture shows its grid; nothing else is badged
        skin.buildLists(groups, onPick)           groups = { { title, modes = { { id, text }, ... } }, ... }:
                                                  a switch segment per group, a tab per list; picking a
                                                  group picks its list of the same name, or its first
        skin.setActiveList(id)
        skin.addTab(parent, name, text, order) -> button   a filter tab (All, Static, ...)
        skin.setActiveTab(button)
        skin.makeMenuOption(menu, name, order) -> button
        skin.setOptionActive(button, label, on)
      InventoryLayout assigns skin.layout(showTabs), skin.selection and the hosts (setListHosts /
      setFilterButton). Active states are kept here and repainted after a theme change.
]]

local C = require(script.Parent.Parent.Constants)
local W = require(script.Parent.Parent.Widgets)
local TypeScale = require(script.Parent.Parent.TypeScale)
local T = C.T

local RING = 2
local QUICK = 20
local BADGE_HEIGHT = 16
local ALL_TAB = "TabAll"

local Skin = {}

function Skin.new(metrics)
    local skin = { metrics = metrics }

    local tabs = {}
    local activeTab = nil
    local groupHost = nil
    local listHost = nil
    local groups = {}
    local groupButtons = {}
    local listButtons = {}
    local activeList = nil
    local filterButton = nil
    local filterLines = {}
    -- Option button -> whether it is ticked. Weak keys: the wiring destroys options on
    -- every rebuild.
    local optionOn = setmetatable({}, { __mode = "k" })

    local function groupOf(listId)
        for index, group in ipairs(groups) do
            for _, pair in ipairs(group.modes) do
                if pair[1] == listId then
                    return index, pair[2]
                end
            end
        end
        return nil, nil
    end

    local function paintLists()
        local activeGroup = groupOf(activeList)
        for index, button in pairs(groupButtons) do
            W.paintSegment(button, index == activeGroup)
        end
        for listId, button in pairs(listButtons) do
            button.Visible = groupOf(listId) == activeGroup
            W.paintSegment(button, listId == activeList)
        end
    end

    -- The filter button is filled while a tab other than All or any option narrows the
    -- list.
    local function paintFilterButton()
        if not filterButton then
            return
        end
        local filtering = activeTab ~= nil and activeTab.Name ~= ALL_TAB
        for option, on in pairs(optionOn) do
            if on and option.Parent and option.Name ~= "All" then
                filtering = true
            end
        end
        filterButton.BackgroundColor3 = filtering and T.Accent or T.BlobBg
        for _, line in ipairs(filterLines) do
            line.BackgroundColor3 = filtering and T.OnAccent or T.MutedGold
        end
    end

    local function paintTabs()
        for _, tab in ipairs(tabs) do
            W.paintSegment(tab, tab == activeTab)
        end
        paintFilterButton()
    end

    -- Segments repaint themselves after a theme change (WidgetSegments); the filter
    -- button is ours.
    table.insert(W.getThemed().repaints, paintFilterButton)

    function skin.setListHosts(groupFrame, listFrame)
        groupHost = groupFrame
        listHost = listFrame
    end

    function skin.setFilterButton(button, lines)
        filterButton = button
        filterLines = lines
        paintFilterButton()
    end

    function skin.addTab(parent, name, text, order)
        local tab = W.makeSegment(parent, name, text, order, { fill = true })
        table.insert(tabs, tab)
        return tab
    end

    function skin.setActiveTab(button)
        activeTab = button
        paintTabs()
    end

    function skin.buildLists(groupList, onPick)
        for _, button in pairs(groupButtons) do
            button:Destroy()
        end
        for _, button in pairs(listButtons) do
            button:Destroy()
        end
        groups = groupList
        groupButtons = {}
        listButtons = {}

        local listOrder = 0
        for groupIndex, group in ipairs(groups) do
            local segment = W.makeSegment(groupHost, group.title, group.title, groupIndex)
            groupButtons[groupIndex] = segment
            segment.Activated:Connect(function()
                local activeGroup, activeText = groupOf(activeList)
                if activeGroup == groupIndex then
                    return
                end
                local target = group.modes[1][1]
                for _, pair in ipairs(group.modes) do
                    if pair[2] == activeText then
                        target = pair[1]
                    end
                end
                onPick(target)
            end)

            for _, pair in ipairs(group.modes) do
                local listId = pair[1]
                listOrder += 1
                local tab = W.makeSegment(listHost, listId, pair[2], listOrder, { fill = true })
                listButtons[listId] = tab
                tab.Activated:Connect(function()
                    onPick(listId)
                end)
            end
        end
        paintLists()
    end

    function skin.setActiveList(listId)
        activeList = listId
        paintLists()
    end

    function skin.makeMenuOption(menu, name, order)
        return W.makeMenuItem(menu, name, name, order)
    end

    function skin.setOptionActive(button, label, on)
        button.Text = on and (label .. "  \u{2713}") or label
        button.TextColor3 = on and T.BrightGold or T.MutedGold
        optionOn[button] = on
        paintFilterButton()
    end

    -- One grid tile, backing and image apart: InventoryWiring puts a 3D viewport between
    -- them for assets.
    function skin.makeCell(grid, index)
        local tile = metrics.Tile
        local corner = UDim.new(0, metrics.TileCorner)

        local wrapper = Instance.new("Frame")
        wrapper.Name = "TW" .. index
        wrapper.BackgroundTransparency = 1
        wrapper.Size = UDim2.new(0, tile + metrics.TileGap, 0, tile + metrics.TileName + metrics.TileGap)
        wrapper.Parent = grid

        local backing = Instance.new("Frame")
        backing.Name = "Tile"
        backing.BorderSizePixel = 0
        backing.Size = UDim2.new(0, tile, 0, tile)
        backing.ZIndex = 0
        W.paint(backing, "BackgroundColor3", "Sunken")
        backing.Parent = wrapper
        W.addCorner(backing, corner)
        local outline = W.addStroke(backing)

        local image = Instance.new("ImageButton")
        image.Name = "Thumb"
        image.BackgroundTransparency = 1
        image.BorderSizePixel = 0
        image.Size = UDim2.new(0, tile, 0, tile)
        image.ScaleType = Enum.ScaleType.Fit
        image.Parent = wrapper
        W.addCorner(image, corner)

        local ring = Instance.new("Frame")
        ring.Name = "HL"
        ring.BackgroundTransparency = 1
        ring.Size = UDim2.new(1, 0, 1, 0)
        ring.ZIndex = 2
        ring.Visible = false
        ring.Parent = image
        W.addCorner(ring, corner)
        local ringStroke = Instance.new("UIStroke")
        ringStroke.Thickness = RING
        ringStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        W.paint(ringStroke, "Color", "Focus")
        ringStroke.Parent = ring

        local star = Instance.new("TextLabel")
        star.Name = "Fav"
        star.BackgroundTransparency = 1
        star.Text = "\u{2605}"
        star.Size = UDim2.new(0, 16, 0, 16)
        star.Position = UDim2.new(0, 4, 0, 3)
        star.ZIndex = 3
        star.Visible = false
        TypeScale.style(star, "Caption")
        W.paint(star, "TextColor3", "Focus")
        star.Parent = image

        local quick = Instance.new("TextButton")
        quick.Name = "QI"
        quick.BackgroundColor3 = T.BlobBg
        quick.BorderSizePixel = 0
        quick.Text = "+"
        quick.Size = UDim2.new(0, QUICK, 0, QUICK)
        quick.Position = UDim2.new(1, -(QUICK + 4), 1, -(QUICK + 4))
        quick.ZIndex = 3
        quick.Visible = false
        TypeScale.style(quick, "Button")
        W.paint(quick, "TextColor3", "TextHeading")
        quick.Parent = image
        W.addCorner(quick, UDim.new(1, 0))
        W.addStroke(quick)
        table.insert(W.getThemed().blobs, quick)

        local badge = Instance.new("TextLabel")
        badge.Name = "TypeBadge"
        badge.BackgroundTransparency = 0.15
        badge.BorderSizePixel = 0
        badge.Text = ""
        badge.AutomaticSize = Enum.AutomaticSize.X
        badge.Size = UDim2.new(0, 0, 0, BADGE_HEIGHT)
        badge.Position = UDim2.new(0, 4, 1, -(BADGE_HEIGHT + 4))
        badge.ZIndex = 3
        badge.Visible = false
        TypeScale.style(badge, "Caption")
        W.paint(badge, "BackgroundColor3", "Panel")
        W.paint(badge, "TextColor3", "TextLabel")
        badge.Parent = image
        W.addCorner(badge, UDim.new(0, 4))
        W.addPadding(badge, 5, 5, 0, 0)

        -- Always present: the wiring writes the entry's name here and the tooltip reads
        -- it back.
        local name = Instance.new("TextLabel")
        name.Name = "Name"
        name.BackgroundTransparency = 1
        name.Text = ""
        name.TextTruncate = Enum.TextTruncate.AtEnd
        name.TextXAlignment = Enum.TextXAlignment.Center
        name.Size = UDim2.new(0, tile, 0, metrics.TileName)
        name.Position = UDim2.new(0, 0, 0, tile + 2)
        name.Visible = metrics.TileName > 0
        TypeScale.style(name, "Caption")
        W.paint(name, "TextColor3", "TextSecondary")
        name.Parent = wrapper

        return {
            wrapper = wrapper,
            img = image,
            nameLabel = name,
            highlight = ring,
            quickInsert = quick,
            favStar = star,
            typeBadge = badge,
            outline = outline
        }
    end

    function skin.setCellHover(cell, hovered)
        cell.outline.Color = hovered and T.OutlineHover or T.Border
    end

    -- A sheet's badge is its grid, `grid` x `gridRows`, square without rows (as
    -- GridText.of reads it).
    function skin.setCellBadge(cell, entry)
        local columns = entry.grid
        local rows = entry.gridRows or columns
        local isSheet = entry._type == nil and columns ~= nil and columns * rows > 1
        cell.typeBadge.Visible = isSheet
        if isSheet then
            cell.typeBadge.Text = columns .. "\u{00D7}" .. rows
        end
    end

    return skin
end

return Skin
