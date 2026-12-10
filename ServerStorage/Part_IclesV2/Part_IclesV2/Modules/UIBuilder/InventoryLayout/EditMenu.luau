--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    InventoryLayout/EditMenu  -  the Edit button's menu on the Inventory's multi-select strip, alike in
    every mode: what changes on all selected local textures at once.
      EditMenu.build(button, host, width, opensUp) -> parts: menu (hidden; the wiring shows it),
        place() (puts it at the button on opening), gridBox (a Grid for every selected texture, set
        on Enter), list (one row per custom filter), makeRow(name, text, order) -> TextButton
      EditMenu.makeInput(row, placeholder) -> TextBox   over a menu row, hidden until shown (a new
        filter's name, or a rename)
      EditMenu.addRowTools(row) -> rename, remove       "Rename" and "Delete" at the row's right end
    The menu is a child of `host` (the strip, or the panel in Classic), never of the button: a button
    as wide as its text grows to hold what is inside it. It opens over the grid: upward where the
    strip docks at the bottom, downward in Classic. InventoryWiring/InventoryEdit wires the parts;
    InventoryWiring/InventoryFilters uses the row helpers on the Filters menu's rows.
]]

local C = require(script.Parent.Parent.Constants)
local W = require(script.Parent.Parent.Widgets)
local TypeScale = require(script.Parent.Parent.TypeScale)
local T = C.T
local LAYOUT = C.LAYOUT

local MENU_Z = 30
-- Gap between the button and its menu.
local LIFT = 6
local GRID_LABEL = 40
local CAPTION_HEIGHT = 16
-- Rows shown before the list scrolls.
local MAX_ROWS = 6
-- A row tool's width, room for "Delete?": in text sizes, or in pixels in Classic (one
-- caption size).
local TOOL_WIDTH = 3.5
local TOOL_WIDTH_CLASSIC = 40
local TOOL_GAP = 2
local TOOL_MARGIN = 4

local EditMenu = {}

function EditMenu.makeInput(row, placeholder)
    local box = Instance.new("TextBox")
    box.Name = "Input"
    box.BorderSizePixel = 0
    box.Text = ""
    box.PlaceholderText = placeholder
    box.PlaceholderColor3 = T.DarkGold
    box.TextXAlignment = Enum.TextXAlignment.Left
    box.ClearTextOnFocus = false
    box.Size = UDim2.new(1, 0, 1, 0)
    box.ZIndex = row.ZIndex + 2
    box.Visible = false
    TypeScale.style(box, "Label")
    W.paint(box, "BackgroundColor3", "Sunken")
    W.paint(box, "TextColor3", "TextPrimary")
    box.Parent = row
    W.addCorner(box)
    return box
end

function EditMenu.addRowTools(row)
    local toolWidth = C.MODE.Structure.Classic and TOOL_WIDTH_CLASSIC or math.floor(T.TextSize * TOOL_WIDTH)
    local width = toolWidth * 2 + TOOL_GAP

    -- The row's padding keeps its text clear of the tools, which sit in that padding.
    local padding = row:FindFirstChildOfClass("UIPadding")
    if not padding then
        padding = Instance.new("UIPadding")
        padding.Parent = row
    end
    padding.PaddingRight = UDim.new(0, width + TOOL_MARGIN * 2)

    local holder = Instance.new("Frame")
    holder.Name = "Tools"
    holder.BackgroundTransparency = 1
    holder.AnchorPoint = Vector2.new(1, 0)
    holder.Position = UDim2.new(1, width + TOOL_MARGIN, 0, 0)
    holder.Size = UDim2.new(0, width, 1, 0)
    holder.ZIndex = row.ZIndex + 1
    holder.Parent = row
    W.addListLayout(holder, TOOL_GAP, Enum.FillDirection.Horizontal)

    local function makeTool(name, text, order, role)
        local tool = Instance.new("TextButton")
        tool.Name = name
        tool.BackgroundTransparency = 1
        tool.BorderSizePixel = 0
        tool.Text = text
        tool.Size = UDim2.new(0, toolWidth, 1, 0)
        tool.LayoutOrder = order
        tool.ZIndex = holder.ZIndex
        TypeScale.style(tool, "Caption")
        W.paint(tool, "TextColor3", role)
        tool.Parent = holder
        return tool
    end
    return makeTool("Rename", "Rename", 1, "TextSecondary"), makeTool("Remove", "Delete", 2, "Red")
end

-- width: a number, or a function that follows the layout.
function EditMenu.build(button, host, width, opensUp)
    local menu = W.makeMenu(host, "EditMenu", width)
    menu.Active = true
    menu.ZIndex = MENU_Z
    menu.AnchorPoint = opensUp and Vector2.new(0, 1) or Vector2.new(1, 0)

    local gridBox = W.makeNumberRow(menu, "Grid", "Grid", "", GRID_LABEL, 0)
    -- InventoryWiring/InventoryEdit puts this hint back after it has shown an answer.
    gridBox.PlaceholderText = "4, 3x2 or 0 for none"
    gridBox.TextXAlignment = Enum.TextXAlignment.Left

    W.makeDivider(menu, 1)

    local caption = Instance.new("TextLabel")
    caption.Name = "FiltersCaption"
    caption.BackgroundTransparency = 1
    caption.Text = "In filters"
    caption.TextXAlignment = Enum.TextXAlignment.Left
    caption.Size = UDim2.new(1, 0, 0, CAPTION_HEIGHT)
    caption.LayoutOrder = 2
    TypeScale.style(caption, "Caption")
    W.paint(caption, "TextColor3", "TextSecondary")
    caption.Parent = menu
    W.addPadding(caption, 8, 8, 0, 0)

    local list = Instance.new("ScrollingFrame")
    list.Name = "Filters"
    list.BackgroundTransparency = 1
    list.BorderSizePixel = 0
    list.Size = UDim2.new(1, 0, 0, 0)
    list.CanvasSize = UDim2.new(0, 0, 0, 0)
    list.AutomaticCanvasSize = Enum.AutomaticSize.Y
    list.ScrollBarThickness = 3
    list.ScrollBarImageColor3 = T.ScrollBar
    list.LayoutOrder = 3
    list.Parent = menu
    W.addListLayout(list, 2)
    table.insert(W.getThemed().scrollbars, list)

    local function fitToRows()
        local rowStep = LAYOUT.Row - 4 + 2
        local count = 0
        for _, child in ipairs(list:GetChildren()) do
            if child:IsA("TextButton") then
                count += 1
            end
        end
        list.Size = UDim2.new(1, 0, 0, math.min(count, MAX_ROWS) * rowStep)
    end
    list.ChildAdded:Connect(fitToRows)
    list.ChildRemoved:Connect(fitToRows)

    local parts = { menu = menu, gridBox = gridBox, list = list }

    -- Above the button with its left edge on the button's, or below it with its right
    -- edge on the button's. In shares of the host, so no UIScale enters.
    function parts.place()
        local hostSize = host.AbsoluteSize
        if hostSize.X <= 0 or hostSize.Y <= 0 then
            return
        end
        local corner = button.AbsolutePosition - host.AbsolutePosition
        local left = corner.X / hostSize.X
        local top = corner.Y / hostSize.Y
        if opensUp then
            menu.Position = UDim2.new(left, 0, top, -LIFT)
        else
            local right = left + button.AbsoluteSize.X / hostSize.X
            local bottom = top + button.AbsoluteSize.Y / hostSize.Y
            menu.Position = UDim2.new(right, 0, bottom, LIFT)
        end
    end

    function parts.makeRow(name, text, order)
        local row = W.makeMenuItem(list, name, text, order)
        row.ZIndex = MENU_Z + 1
        return row
    end

    return parts
end

return EditMenu
