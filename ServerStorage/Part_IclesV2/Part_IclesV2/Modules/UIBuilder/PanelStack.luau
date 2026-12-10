--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    PanelStack  -  keeps the floating panels in the order last used: the panel last pressed, dragged
    or opened draws over the others. Loaded by Widgets.luau; adds to W:
      watchPanelStack(screenGui)         starts the ordering for a ScreenGui's top-level panels
      raisePanel(panel)                  brings a stacked panel to the front
      getPanelOrder()                    the stacked panels, least recently used first
      linkPanelBackground(panel, image)  from Widgets.attachPanelBackground: the image stays one layer under
    Stacked: each direct GuiObject child of the ScreenGui, not a button, with a ZIndex from 1 to
    POPUP_FLOOR - 1 when added; its ZIndex is this module's from then on. Popups (menus, modals and
    their backdrops, toasts, option lists, the Config and Hit Filter panels) keep a ZIndex of
    POPUP_FLOOR or more and stay over every panel. Layers run down from POPUP_FLOOR - 2, two per
    showing panel: the panel, then its background image.
    Mutates the LIVE top-level panels' and background images' ZIndex; nothing is saved. Runs on a
    mouse press over a panel and on a panel becoming visible; tells PanelPush each time
    (W.requestPanelPush), which reads the list.
]]

local UserInputService = game:GetService("UserInputService")

local POPUP_FLOOR = 20
local TOP_LAYER = POPUP_FLOOR - 2
local BACKGROUND_NAME = "PanelBackgroundImage"

return function(W)
    local gui = nil
    -- Stacked panels, least recently used first.
    local order = {}
    local stacked = {}
    local backgroundOf = setmetatable({}, { __mode = "k" })
    local isBackground = setmetatable({}, { __mode = "k" })

    -- Hands out the layers, the most recently used showing panel on top; panels that left
    -- the ScreenGui are dropped.
    local function applyLayers()
        local layer = TOP_LAYER
        for index = #order, 1, -1 do
            local panel = order[index]
            if panel.Parent ~= gui then
                table.remove(order, index)
                stacked[panel] = nil
            elseif panel.Visible then
                panel.ZIndex = layer
                local background = backgroundOf[panel]
                if background then
                    background.ZIndex = layer - 1
                end
                layer -= 2
            end
        end
        W.requestPanelPush()
    end

    -- The live list: PanelPush reads it and must not change it.
    function W.getPanelOrder()
        return order
    end

    function W.raisePanel(panel)
        if not stacked[panel] then
            return
        end
        local index = table.find(order, panel)
        if index then
            table.remove(order, index)
        end
        table.insert(order, panel)
        applyLayers()
    end

    function W.linkPanelBackground(panel, image)
        backgroundOf[panel] = image
        isBackground[image] = true
        if stacked[panel] then
            image.ZIndex = panel.ZIndex - 1
        end
    end

    local function adopt(child)
        if stacked[child] or isBackground[child] or child.Parent ~= gui then
            return
        end
        if not child:IsA("GuiObject") or child:IsA("GuiButton") or child.Name == BACKGROUND_NAME then
            return
        end
        if child.ZIndex < 1 or child.ZIndex >= POPUP_FLOOR then
            return
        end
        stacked[child] = true
        table.insert(order, child)
        table.insert(
            W.getUISConnections(),
            child:GetPropertyChangedSignal("Visible"):Connect(function()
                if child.Visible then
                    W.raisePanel(child)
                end
            end)
        )
        if child.Visible then
            applyLayers()
        end
    end

    local function contains(object, point)
        local origin = object.AbsolutePosition
        local size = object.AbsoluteSize
        return point.X >= origin.X
            and point.Y >= origin.Y
            and point.X <= origin.X + size.X
            and point.Y <= origin.Y + size.Y
    end

    -- The top-level object drawn last at `point`: the highest ZIndex, the later sibling
    -- on a tie. A popup or a modal backdrop over a panel is found first, so a press on it
    -- raises nothing.
    local function topmostAt(point)
        local best = nil
        for _, child in ipairs(gui:GetChildren()) do
            if child:IsA("GuiObject") and child.Visible and not isBackground[child] and contains(child, point) then
                if best == nil or child.ZIndex >= best.ZIndex then
                    best = child
                end
            end
        end
        return best
    end

    function W.watchPanelStack(screenGui)
        gui = screenGui
        order = {}
        stacked = {}
        for _, child in ipairs(gui:GetChildren()) do
            adopt(child)
        end
        local connections = W.getUISConnections()
        table.insert(
            connections,
            gui.ChildAdded:Connect(function(child)
                -- Deferred: a builder sets ZIndex and Visible around the line that
                -- parents the frame.
                task.defer(adopt, child)
            end)
        )
        table.insert(
            connections,
            UserInputService.InputBegan:Connect(function(input)
                local kind = input.UserInputType
                if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.MouseButton2 then
                    return
                end
                if not gui.Enabled then
                    return
                end
                local top = topmostAt(UserInputService:GetMouseLocation())
                if top and stacked[top] then
                    W.raisePanel(top)
                end
            end)
        )
    end
end
