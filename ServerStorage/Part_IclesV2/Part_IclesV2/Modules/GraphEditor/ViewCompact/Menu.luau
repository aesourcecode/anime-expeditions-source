--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ViewCompact/Menu: the "..." menu of the compact graph window, a small list of caption-sized rows.
    A popup of the ScreenGui, not of the window, so the small window cannot clip it; its layer is above
    every panel's.
      Menu.new(screenGui, anchor, metrics, connections) -> menu
        menu.frame                                      the popup surface
        menu.addItem(name, text) -> button              an action row
        menu.addPair(name, text, name, text) -> button, button   two actions side by side
        menu.addTick(name, text) -> button              a row with a tick at its right end while on
        menu.setTick(button, on) / menu.isTicked(button)
        menu.addNumber(name, label, text) -> box, row   a label and a small number field
        menu.addDivider()
        menu.setShown(row, shown)                       hides or shows a row, then refits
        menu.open() / menu.close() / menu.toggle() / menu.isOpen()
    Opens under `anchor` from its left edge (mostly beside the window, off the plot), or right-aligned
    to it when there is no room; stays on screen, as tall as its rows up to the room below, then
    scrolls. A press outside closes it. `connections` receives the input connection, dropped on Destroy.
]]

local UserInputService = game:GetService("UserInputService")

local UIBuilder = script.Parent.Parent.Parent.UIBuilder
local C = require(UIBuilder.Constants)
local W = require(UIBuilder.Widgets)
local TypeScale = require(UIBuilder.TypeScale)

-- PanelStack leaves layers of 20 and up alone; dialogs sit at 200.
local MENU_LAYER = 60
local SCREEN_MARGIN = 8
local SURFACE_PAD = 3
local ROW_GAP = 1
local SCROLLBAR = 3
-- Rows always shown, however little room there is under the anchor.
local LEAST_ROWS = 3
local TICK = "\u{2713}"
local TICK_WIDTH = 12
-- A number row's label starts where the items' text does.
local LABEL_INSET = 8
local FIELD_INSET = 2

local Menu = {}

local function contains(object, point)
    local origin = object.AbsolutePosition
    local size = object.AbsoluteSize
    return point.X >= origin.X and point.Y >= origin.Y and point.X <= origin.X + size.X and point.Y <= origin.Y + size.Y
end

function Menu.new(screenGui, anchor, metrics, connections)
    local menu = {}
    local order = 0
    local width = metrics.MenuWidth
    local rowHeight = metrics.MenuRow
    local tickOf = setmetatable({}, { __mode = "k" })

    local frame = Instance.new("Frame")
    frame.Name = "GraphMenu"
    frame.BorderSizePixel = 0
    frame.Active = true
    frame.Visible = false
    frame.ZIndex = MENU_LAYER
    -- The window's own colour, solid: the menu reads as a part of the window it hangs
    -- from.
    W.paint(frame, "BackgroundColor3", "PanelBg")
    frame.Parent = screenGui
    W.addCorner(frame)
    W.addStroke(frame)
    menu.frame = frame

    local list = Instance.new("ScrollingFrame")
    list.Name = "Rows"
    list.BackgroundTransparency = 1
    list.BorderSizePixel = 0
    list.Position = UDim2.new(0, SURFACE_PAD, 0, SURFACE_PAD)
    list.Size = UDim2.new(1, -SURFACE_PAD * 2, 1, -SURFACE_PAD * 2)
    list.CanvasSize = UDim2.new(0, 0, 0, 0)
    list.AutomaticCanvasSize = Enum.AutomaticSize.Y
    list.ScrollingDirection = Enum.ScrollingDirection.Y
    list.ScrollBarThickness = SCROLLBAR
    list.ScrollBarImageColor3 = C.T.ScrollBar
    list.Parent = frame
    W.addListLayout(list, ROW_GAP)
    table.insert(W.getThemed().scrollbars, list)

    local function nextOrder()
        order += 1
        return order
    end

    -- The shared menu row at this menu's size: caption text, a shorter row.
    local function makeRowButton(parent, name, text, rowOrder)
        local item = W.makeMenuItem(parent, name, text, rowOrder)
        item.Size = UDim2.new(1, 0, 0, rowHeight)
        TypeScale.style(item, "Caption")
        return item
    end

    local function makeRowFrame(name)
        local row = Instance.new("Frame")
        row.Name = name
        row.BackgroundTransparency = 1
        row.Size = UDim2.new(1, 0, 0, rowHeight)
        row.LayoutOrder = nextOrder()
        row.Parent = list
        return row
    end

    -- Height of the showing rows. Counted from the rows' own sizes: they are fixed
    -- offsets.
    local function rowsHeight()
        local height = 0
        local count = 0
        for _, child in ipairs(list:GetChildren()) do
            if child:IsA("GuiObject") and child.Visible then
                height += child.Size.Y.Offset
                count += 1
            end
        end
        return height + math.max(count - 1, 0) * ROW_GAP
    end

    -- Everything here is in the ScreenGui's own units: screen pixels over its UIScale.
    local function place()
        local guiScale = screenGui:FindFirstChildOfClass("UIScale")
        local scale = (guiScale and guiScale.Scale > 0) and guiScale.Scale or 1
        local screen = screenGui.AbsoluteSize / scale
        local corner = (anchor.AbsolutePosition - screenGui.AbsolutePosition) / scale
        local anchorSize = anchor.AbsoluteSize / scale

        local wanted = rowsHeight() + SURFACE_PAD * 2
        local least = LEAST_ROWS * (rowHeight + ROW_GAP) + SURFACE_PAD * 2
        local roomBelow = screen.Y - (corner.Y + anchorSize.Y) - SCREEN_MARGIN
        local height = math.min(wanted, math.max(roomBelow, least))

        local left = corner.X
        if left + width > screen.X - SCREEN_MARGIN then
            left = corner.X + anchorSize.X - width
        end
        left = math.clamp(left, SCREEN_MARGIN, math.max(screen.X - width - SCREEN_MARGIN, SCREEN_MARGIN))
        local top = math.min(corner.Y + anchorSize.Y, math.max(screen.Y - height - SCREEN_MARGIN, SCREEN_MARGIN))
        frame.Position = UDim2.fromOffset(left, top)
        frame.Size = UDim2.fromOffset(width, height)
    end

    function menu.addItem(name, text)
        return makeRowButton(list, name, text, nextOrder())
    end

    function menu.addPair(firstName, firstText, secondName, secondText)
        local row = makeRowFrame(firstName .. secondName)
        local first = makeRowButton(row, firstName, firstText, 1)
        first.Size = UDim2.new(0.5, 0, 1, 0)
        local second = makeRowButton(row, secondName, secondText, 2)
        second.Position = UDim2.new(0.5, 0, 0, 0)
        second.Size = UDim2.new(0.5, 0, 1, 0)
        return first, second
    end

    function menu.addTick(name, text)
        local item = makeRowButton(list, name, text, nextOrder())
        local tick = Instance.new("TextLabel")
        tick.Name = "Tick"
        tick.BackgroundTransparency = 1
        tick.Text = TICK
        tick.AnchorPoint = Vector2.new(1, 0)
        tick.Position = UDim2.new(1, 0, 0, 0)
        tick.Size = UDim2.new(0, TICK_WIDTH, 1, 0)
        tick.Visible = false
        TypeScale.style(tick, "Caption")
        W.paint(tick, "TextColor3", "TextPrimary")
        tick.Parent = item
        tickOf[item] = tick
        return item
    end

    function menu.setTick(item, on)
        tickOf[item].Visible = on == true
    end

    function menu.isTicked(item)
        return tickOf[item].Visible
    end

    function menu.addNumber(name, labelText, defaultText)
        local row = makeRowFrame(name)
        local fieldRoom = metrics.MenuField + FIELD_INSET

        local label = W.makeRowLabel(row, labelText, 0)
        label.Position = UDim2.new(0, LABEL_INSET, 0, 0)
        label.Size = UDim2.new(1, -(LABEL_INSET + fieldRoom), 1, 0)
        TypeScale.style(label, "Caption")

        local box, field = W.makeTextField(row, name, defaultText, Enum.TextXAlignment.Right)
        TypeScale.style(box, "Caption")
        field.AnchorPoint = Vector2.new(1, 0.5)
        field.Position = UDim2.new(1, -FIELD_INSET, 0.5, 0)
        field.Size = UDim2.new(0, metrics.MenuField, 1, -FIELD_INSET)
        return box, row
    end

    function menu.addDivider()
        return W.makeDivider(list, nextOrder())
    end

    function menu.setShown(row, shown)
        row.Visible = shown
        if frame.Visible then
            place()
        end
    end

    function menu.isOpen()
        return frame.Visible
    end

    function menu.open()
        place()
        list.CanvasPosition = Vector2.new(0, 0)
        frame.Visible = true
    end

    function menu.close()
        frame.Visible = false
    end

    function menu.toggle()
        if frame.Visible then
            menu.close()
        else
            menu.open()
        end
    end

    anchor.Activated:Connect(menu.toggle)
    table.insert(
        connections,
        UserInputService.InputBegan:Connect(function(input)
            if not frame.Visible then
                return
            end
            local kind = input.UserInputType
            if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.MouseButton2 then
                return
            end
            -- A press on the anchor is left to its Activated, which closes the menu
            -- itself.
            local mouse = UserInputService:GetMouseLocation()
            if contains(frame, mouse) or contains(anchor, mouse) then
                return
            end
            menu.close()
        end)
    )

    return menu
end

return Menu
