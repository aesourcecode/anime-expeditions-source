--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    PanelPush  -  a panel whose content scrolls (Properties, the Inventory) gives way to a panel opened
    or moved over it: the covered edge slides back until they no longer overlap or the panel is at its
    minimum, and slides out again once the other moves off or closes. Tool panels lay controls at fixed
    places, so they are never pushed. Loaded by Widgets.luau after PanelStack; adds to W:
      allowPush(panel, minWidth, minHeight)  from a panel's builder: it may give way, down to its resize floor
      watchPanelPush(screenGui)              starts it for that ScreenGui's panels once built and placed
      requestPanelPush()                     PanelStack calls it whenever the layers change
      panelArrived(panel)                    makeDraggable / makeResizable call it on a move or resize by hand
      panelPushed(panel) -> boolean          true while a push holds the panel smaller
      restingPosition(panel) / restingSize(panel) -> UDim2   the panel's own place and size
      releasePushes()                        every panel back to its own place at once
    A panel yields to those that arrived (opened, dragged or resized by hand) after it; a press changes
    its layer but not this order. Rules.giveWay picks the edge. Runs when a stacked panel moves,
    resizes, shows or hides.
    Mutates the LIVE panels' Position and Size while a push lasts; nothing is saved. A write from other
    code to a pushed panel is taken over next frame: a new Position moves its own place by the same
    step, a new Size becomes its own size on that axis.
    Cross-file:
      - Code that keeps a panel's place or size reads restingPosition / restingSize, never Position /
        Size: PanelPersistence, WidgetSections.makeCollapse, PropertiesTabs.
      - Code that sets a Position outright calls releasePushes() first: Reset Layout (UIBuilder),
        PanelPersistence (restored positions).
      - PropertiesTabs leaves its panel's height alone while panelPushed(panel).
      - Workspaces tells a parked panel by its Position: a panel with _workspaceParked is skipped here.
]]

local RunService = game:GetService("RunService")

local Rules = require(script.Rules)

-- Space kept between a pushed edge and the panel in front, before the UI scale.
local GAP = 6
-- Height a push always leaves, before the UI scale: title, search bar and a few rows.
local FLOOR_HEIGHT = 160
-- Exponential approach: each frame covers 1 - exp(-FOLLOW_RATE * dt) of the travel left.
local FOLLOW_RATE = 18
local SETTLE_PIXELS = 0.5
local PARKED_ATTRIBUTE = "_workspaceParked"
local EDGES = { "Left", "Top", "Right", "Bottom" }
-- Position and Size too: a disabled ScreenGui lays out only when read and signals no
-- absolute change.
local WATCHED = { "Position", "Size", "AbsolutePosition", "AbsoluteSize" }

return function(W)
    local gui = nil
    -- panel -> { minWidth, minHeight, held, inset, goal, restPosition, restSize,
    -- writtenPosition, writtenSize }; inset and goal per edge in screen pixels; rest and
    -- written only while held.
    local pushable = setmetatable({}, { __mode = "k" })
    local tracked = setmetatable({}, { __mode = "k" })
    -- Tracked panels, the one that arrived last at the end.
    local arrivals = {}
    local dirty = false
    local moving = false
    local frameConnection = nil

    function W.requestPanelPush()
        dirty = true
    end

    -- Popups and dialogs are draggable too but never tracked: they push nothing.
    function W.panelArrived(panel)
        if not tracked[panel] or arrivals[#arrivals] == panel then
            return
        end
        local index = table.find(arrivals, panel)
        if index then
            table.remove(arrivals, index)
        end
        table.insert(arrivals, panel)
        dirty = true
    end

    -- Screen pixels per Position and per Size offset: a panel's own UIScale scales Size,
    -- not Position.
    local function scalesOf(panel)
        local guiScale = gui:FindFirstChildOfClass("UIScale")
        local screenScale = 1
        if guiScale and guiScale.Scale > 0 then
            screenScale = guiScale.Scale
        end
        local ownScale = panel:FindFirstChildOfClass("UIScale")
        local sizeScale = screenScale
        if ownScale and ownScale.Scale > 0 then
            sizeScale = screenScale * ownScale.Scale
        end
        return screenScale, sizeScale
    end

    -- Takes over what other code wrote to a pushed panel since this module's last write.
    local function absorb(panel, state)
        local position = panel.Position
        local size = panel.Size
        if position ~= state.writtenPosition then
            state.restPosition += position - state.writtenPosition
            state.writtenPosition = position
        end
        if size ~= state.writtenSize then
            local restX = state.restSize.X
            local restY = state.restSize.Y
            if size.X ~= state.writtenSize.X then
                restX = size.X
                state.inset.Left = 0
                state.inset.Right = 0
            end
            if size.Y ~= state.writtenSize.Y then
                restY = size.Y
                state.inset.Top = 0
                state.inset.Bottom = 0
            end
            state.restSize = UDim2.new(restX, restY)
            state.writtenSize = size
        end
    end

    -- The panel's own place less its insets, both rounded alike so the unpushed edge
    -- stays still.
    local function write(panel, state)
        local inset = state.inset
        local screenScale, sizeScale = scalesOf(panel)
        local anchor = panel.AnchorPoint
        local restPosition = state.restPosition
        local restSize = state.restSize
        local shiftX = (inset.Left * (1 - anchor.X) - inset.Right * anchor.X) / screenScale
        local shiftY = (inset.Top * (1 - anchor.Y) - inset.Bottom * anchor.Y) / screenScale
        local lostWidth = (inset.Left + inset.Right) / sizeScale
        local lostHeight = (inset.Top + inset.Bottom) / sizeScale
        panel.Position = UDim2.new(
            restPosition.X.Scale,
            math.round(restPosition.X.Offset + shiftX),
            restPosition.Y.Scale,
            math.round(restPosition.Y.Offset + shiftY)
        )
        panel.Size = UDim2.new(
            restSize.X.Scale,
            math.round(restSize.X.Offset - lostWidth),
            restSize.Y.Scale,
            math.round(restSize.Y.Offset - lostHeight)
        )
        state.writtenPosition = panel.Position
        state.writtenSize = panel.Size
    end

    local function hold(panel, state)
        state.held = true
        state.restPosition = panel.Position
        state.restSize = panel.Size
        state.writtenPosition = panel.Position
        state.writtenSize = panel.Size
    end

    -- Puts a pushed panel back at its own place without the slide.
    local function release(panel, state)
        absorb(panel, state)
        for _, edge in ipairs(EDGES) do
            state.inset[edge] = 0
            state.goal[edge] = 0
        end
        write(panel, state)
        state.held = false
    end

    -- The panel's box at its own place (its box less the push); exact only right after
    -- absorb.
    local function restRect(panel, state)
        local origin = panel.AbsolutePosition
        local size = panel.AbsoluteSize
        local rect = { Left = origin.X, Top = origin.Y, Right = origin.X + size.X, Bottom = origin.Y + size.Y }
        if not (state and state.held) then
            return rect
        end
        local screenScale, sizeScale = scalesOf(panel)
        local anchor = panel.AnchorPoint
        local width = size.X + (state.restSize.X.Offset - state.writtenSize.X.Offset) * sizeScale
        local height = size.Y + (state.restSize.Y.Offset - state.writtenSize.Y.Offset) * sizeScale
        local pointX = origin.X
            + anchor.X * size.X
            + (state.restPosition.X.Offset - state.writtenPosition.X.Offset) * screenScale
        local pointY = origin.Y
            + anchor.Y * size.Y
            + (state.restPosition.Y.Offset - state.writtenPosition.Y.Offset) * screenScale
        rect.Left = pointX - anchor.X * width
        rect.Right = rect.Left + width
        rect.Top = pointY - anchor.Y * height
        rect.Bottom = rect.Top + height
        return rect
    end

    -- Sets a panel's goal from the boxes in front and shrinks `rect` to the box it will
    -- end up with.
    local function aim(panel, state, rect, front)
        local screenScale, sizeScale = scalesOf(panel)
        local restLeft = rect.Left
        local restTop = rect.Top
        local restRight = rect.Right
        local restBottom = rect.Bottom
        -- A panel already under its minimum (collapsed to its title) does not shrink on
        -- that axis.
        local floorWidth = math.min(state.minWidth * sizeScale, restRight - restLeft)
        local floorHeight = math.min(math.max(state.minHeight, FLOOR_HEIGHT) * sizeScale, restBottom - restTop)
        for _, other in ipairs(front) do
            if Rules.overlaps(rect, other) then
                Rules.giveWay(rect, other, floorWidth, floorHeight, GAP * screenScale)
            end
        end

        local goal = state.goal
        goal.Left = rect.Left - restLeft
        goal.Top = rect.Top - restTop
        goal.Right = restRight - rect.Right
        goal.Bottom = restBottom - rect.Bottom
        local pushed = goal.Left > 0 or goal.Top > 0 or goal.Right > 0 or goal.Bottom > 0
        if pushed and not state.held then
            hold(panel, state)
        end
    end

    local function track(panel)
        if tracked[panel] then
            return
        end
        tracked[panel] = true
        table.insert(arrivals, panel)
        local connections = W.getUISConnections()
        for _, property in ipairs(WATCHED) do
            table.insert(connections, panel:GetPropertyChangedSignal(property):Connect(W.requestPanelPush))
        end
        table.insert(
            connections,
            panel:GetPropertyChangedSignal("Visible"):Connect(function()
                if panel.Visible then
                    W.panelArrived(panel)
                end
                dirty = true
            end)
        )
        table.insert(connections, panel:GetAttributeChangedSignal(PARKED_ATTRIBUTE):Connect(W.requestPanelPush))
    end

    -- Every goal, from the last arrival back: each panel yields to the boxes of later
    -- arrivals.
    local function solve()
        -- A panel PanelStack has taken in since the last pass joins in its layer order.
        for _, panel in ipairs(W.getPanelOrder()) do
            track(panel)
        end
        local front = {}
        for index = #arrivals, 1, -1 do
            local panel = arrivals[index]
            local state = pushable[panel]
            if panel.Parent ~= gui then
                table.remove(arrivals, index)
                continue
            end
            if panel:GetAttribute(PARKED_ATTRIBUTE) then
                continue
            end
            if not panel.Visible then
                if state and state.held then
                    release(panel, state)
                end
                continue
            end
            if state and state.held then
                absorb(panel, state)
            end
            local rect = restRect(panel, state)
            if state then
                aim(panel, state, rect, front)
            end
            table.insert(front, rect)
        end
    end

    -- Moves every pushed panel one frame toward its goal. Returns whether any is still
    -- travelling.
    local function advance(deltaTime)
        local share = 1 - math.exp(-FOLLOW_RATE * deltaTime)
        local travelling = false
        for panel, state in pairs(pushable) do
            if not state.held or panel.Parent ~= gui or panel:GetAttribute(PARKED_ATTRIBUTE) then
                continue
            end
            absorb(panel, state)
            local atRest = true
            for _, edge in ipairs(EDGES) do
                local remaining = state.goal[edge] - state.inset[edge]
                if math.abs(remaining) <= SETTLE_PIXELS then
                    state.inset[edge] = state.goal[edge]
                else
                    state.inset[edge] += remaining * share
                    travelling = true
                end
                if state.inset[edge] ~= 0 then
                    atRest = false
                end
            end
            write(panel, state)
            if atRest then
                state.held = false
            end
        end
        return travelling
    end

    local function onFrame(deltaTime)
        if not dirty and not moving then
            return
        end
        if gui == nil or gui.Parent == nil then
            return
        end
        if dirty then
            dirty = false
            solve()
        end
        moving = advance(deltaTime)
    end

    -- The panel must size itself by Size offsets alone, and its content scroll or reflow
    -- in what is left.
    function W.allowPush(panel, minWidth, minHeight)
        local state = pushable[panel]
        if state then
            state.minWidth = minWidth
            state.minHeight = minHeight
            return
        end
        pushable[panel] = {
            minWidth = minWidth,
            minHeight = minHeight,
            held = false,
            inset = { Left = 0, Top = 0, Right = 0, Bottom = 0 },
            goal = { Left = 0, Top = 0, Right = 0, Bottom = 0 }
        }
    end

    function W.panelPushed(panel)
        local state = pushable[panel]
        return state ~= nil and state.held
    end

    function W.restingPosition(panel)
        local state = pushable[panel]
        if state and state.held then
            absorb(panel, state)
            return state.restPosition
        end
        return panel.Position
    end

    function W.restingSize(panel)
        local state = pushable[panel]
        if state and state.held then
            absorb(panel, state)
            return state.restSize
        end
        return panel.Size
    end

    function W.releasePushes()
        for panel, state in pairs(pushable) do
            if state.held and panel.Parent == gui then
                release(panel, state)
            end
        end
        dirty = true
    end

    -- Panels of an earlier build stay registered until collected; no longer under `gui`,
    -- they are skipped.
    function W.watchPanelPush(screenGui)
        gui = screenGui
        tracked = setmetatable({}, { __mode = "k" })
        arrivals = {}
        dirty = true
        moving = false
        if frameConnection then
            frameConnection:Disconnect()
        end
        frameConnection = RunService.Heartbeat:Connect(onFrame)
        table.insert(W.getUISConnections(), frameConnection)
    end
end
