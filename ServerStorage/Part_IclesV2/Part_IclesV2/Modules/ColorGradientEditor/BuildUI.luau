--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ColorGradientEditor BuildUI
    Classic's body of the colour over life editor: builds the panel and wires its events.
]]

local UserInputService = game:GetService("UserInputService")

-- Corners and strokes go through Widgets, so a theme switch recolours the stroke.
local Widgets = require(script.Parent.Parent.UIBuilder.Widgets)
local function addCorner(p, r)
    return Widgets.addCorner(p, r)
end
local function addStroke(p, T)
    return Widgets.addStroke(p)
end

-- Builds the editor's UI and wires its events; sets its parts on self.
return function(self, PANEL_W, PANEL_H, BAR_H, BAR_SLICES, STOP_W, STOP_H)
    local T = self._T

    local panel = Instance.new("Frame")
    panel.Name = "ColorGradientEditor"
    panel.BackgroundColor3 = T.PanelBg
    panel.BackgroundTransparency = 0
    panel.Position = UDim2.new(0.5, -PANEL_W / 2, 0.3, 0)
    panel.Size = UDim2.new(0, PANEL_W, 0, PANEL_H)
    panel.ClipsDescendants = true
    panel.Active = true
    panel.Visible = false
    panel.ZIndex = 8
    panel.Parent = self._screenGui
    addCorner(panel, "Big")
    addStroke(panel, T)
    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 8)
    pad.PaddingRight = UDim.new(0, 8)
    pad.PaddingTop = UDim.new(0, 6)
    pad.PaddingBottom = UDim.new(0, 6)
    pad.Parent = panel
    self._panel = panel

    local header = Instance.new("Frame")
    header.Name = "Header"
    header.BackgroundTransparency = 1
    header.Size = UDim2.new(1, 0, 0, 20)
    header.Position = UDim2.new(0, 0, 0, 0)
    header.Parent = panel

    self._title = Instance.new("TextLabel")
    self._title.BackgroundTransparency = 1
    self._title.Text = "Color Editor"
    self._title.TextColor3 = T.Gold
    self._title.Font = T.Font
    self._title.TextSize = 11
    self._title.TextXAlignment = Enum.TextXAlignment.Left
    -- A decal layer's title carries the layer's name, of any length: cut short of the
    -- buttons.
    self._title.TextTruncate = Enum.TextTruncate.AtEnd
    self._title.Size = UDim2.new(1, -126, 1, 0)
    self._title.Parent = header

    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "Close"
    closeBtn.BackgroundTransparency = 1
    closeBtn.Text = "X"
    closeBtn.TextColor3 = T.DarkGold
    closeBtn.Font = T.Font
    closeBtn.TextSize = 11
    closeBtn.Size = UDim2.new(0, 16, 1, 0)
    closeBtn.Position = UDim2.new(1, -16, 0, 0)
    closeBtn.ZIndex = 3
    closeBtn.Parent = header
    self._closeBtn = closeBtn

    -- Code / Copy / Paste sit in the header left of the close button (graph editor
    -- layout).
    local HEADER_BTN_W, HEADER_BTN_GAP = 32, 3
    local function makeHeaderBtn(name, text, slot)
        local b = Instance.new("TextButton")
        b.Name = name
        b.BackgroundColor3 = T.BlobBg
        b.BackgroundTransparency = T.BlobAlpha
        b.Text = text
        b.TextColor3 = T.MutedGold
        b.Font = T.Font
        b.TextSize = 9
        b.Size = UDim2.new(0, HEADER_BTN_W, 0, 16)
        b.BorderSizePixel = 0
        b.Position = UDim2.new(1, -(16 + slot * (HEADER_BTN_W + HEADER_BTN_GAP)), 0, 2)
        b.ZIndex = 3
        b.Parent = header
        addCorner(b, UDim.new(0, 3))
        addStroke(b, T)
        return b
    end
    self._pasteBtn = makeHeaderBtn("Paste", "Paste", 1)
    self._copyBtn = makeHeaderBtn("Copy", "Copy", 2)
    self._codeBtn = makeHeaderBtn("Code", "Code", 3)

    local dragHandle = Instance.new("TextButton")
    dragHandle.BackgroundTransparency = 1
    dragHandle.Text = ""
    dragHandle.Size = UDim2.new(1, -20, 1, 0)
    dragHandle.ZIndex = 2
    dragHandle.Parent = header
    self._dragHandle = dragHandle

    local barFrame = Instance.new("Frame")
    barFrame.Name = "GradientBar"
    barFrame.BackgroundColor3 = Color3.new(0, 0, 0)
    barFrame.BorderSizePixel = 0
    barFrame.Size = UDim2.new(1, 0, 0, BAR_H)
    barFrame.Position = UDim2.new(0, 0, 0, 24)
    barFrame.ClipsDescendants = true
    barFrame.Parent = panel
    addCorner(barFrame, UDim.new(0, 3))
    addStroke(barFrame, T)
    self._barFrame = barFrame

    self._barSlices = {}
    for i = 1, BAR_SLICES do
        local slice = Instance.new("Frame")
        slice.Name = "S" .. i
        slice.BorderSizePixel = 0
        slice.BackgroundColor3 = Color3.new(1, 1, 1)
        -- A slice of the user's gradient: the theme's recolouring pass leaves it alone.
        slice:SetAttribute("_noColorRemap", true)
        slice.Size = UDim2.new(1 / BAR_SLICES, 0, 1, 0)
        slice.Position = UDim2.new((i - 1) / BAR_SLICES, 0, 0, 0)
        slice.Parent = barFrame
        self._barSlices[i] = slice
    end

    -- The stop triangles sit below the bar.
    local stopArea = Instance.new("Frame")
    stopArea.Name = "StopArea"
    stopArea.BackgroundTransparency = 1
    stopArea.Size = UDim2.new(1, 0, 0, STOP_H + 4)
    stopArea.Position = UDim2.new(0, 0, 0, 24 + BAR_H)
    stopArea.Parent = panel
    self._stopArea = stopArea

    -- The ghost: a half-transparent triangle that follows the cursor.
    local ghost = Instance.new("TextLabel")
    ghost.Name = "Ghost"
    ghost.BackgroundTransparency = 1
    ghost.Text = "\u{25B2}"
    ghost.TextColor3 = T.DarkGold
    ghost.TextTransparency = 0.6
    ghost.Font = Enum.Font.GothamBold
    ghost.TextSize = 14
    ghost.Size = UDim2.new(0, STOP_W, 0, STOP_H)
    ghost.AnchorPoint = Vector2.new(0.5, 0)
    ghost.Visible = false
    ghost.ZIndex = 5
    ghost.Parent = stopArea
    self._ghost = ghost

    self._stopFrames = {}

    local infoRow = Instance.new("Frame")
    infoRow.Name = "InfoRow"
    infoRow.BackgroundTransparency = 1
    infoRow.Size = UDim2.new(1, 0, 0, 20)
    infoRow.Position = UDim2.new(0, 0, 0, 24 + BAR_H + STOP_H + 6)
    infoRow.Parent = panel

    local timeLbl = Instance.new("TextLabel")
    timeLbl.BackgroundTransparency = 1
    timeLbl.Text = "Time:"
    timeLbl.TextColor3 = T.MutedGold
    timeLbl.Font = T.Font
    timeLbl.TextSize = 9
    timeLbl.Size = UDim2.new(0, 30, 1, 0)
    timeLbl.Parent = infoRow

    self._timeInput = Instance.new("TextBox")
    self._timeInput.BackgroundColor3 = T.BlobBg
    self._timeInput.BackgroundTransparency = T.BlobAlpha
    self._timeInput.Text = "0.00"
    self._timeInput.TextColor3 = T.BrightGold
    self._timeInput.Font = T.Font
    self._timeInput.TextSize = 9
    self._timeInput.Size = UDim2.new(0, 40, 1, 0)
    self._timeInput.Position = UDim2.new(0, 32, 0, 0)
    self._timeInput.ClearTextOnFocus = false
    self._timeInput.BorderSizePixel = 0
    self._timeInput.Parent = infoRow
    addCorner(self._timeInput, UDim.new(0, 3))

    self._deleteBtn = Instance.new("TextButton")
    self._deleteBtn.Name = "Delete"
    self._deleteBtn.BackgroundColor3 = T.BlobBg
    self._deleteBtn.BackgroundTransparency = T.BlobAlpha
    self._deleteBtn.Text = "Delete"
    self._deleteBtn.TextColor3 = T.Red
    self._deleteBtn.Font = T.Font
    self._deleteBtn.TextSize = 9
    self._deleteBtn.Size = UDim2.new(0, 44, 1, 0)
    self._deleteBtn.Position = UDim2.new(1, -44, 0, 0)
    self._deleteBtn.BorderSizePixel = 0
    self._deleteBtn.Parent = infoRow
    addCorner(self._deleteBtn, UDim.new(0, 3))
    addStroke(self._deleteBtn, T)

    local footer = Instance.new("Frame")
    footer.Name = "Footer"
    footer.BackgroundTransparency = 1
    footer.Size = UDim2.new(1, 0, 0, 22)
    footer.Position = UDim2.new(0, 0, 1, -26)
    footer.Parent = panel
    local fl = Instance.new("UIListLayout")
    fl.Padding = UDim.new(0, 4)
    fl.FillDirection = Enum.FillDirection.Horizontal
    fl.SortOrder = Enum.SortOrder.LayoutOrder
    fl.Parent = footer

    local function makeFooterBtn(name, text, color, lo)
        local b = Instance.new("TextButton")
        b.Name = name
        b.BackgroundColor3 = T.BlobBg
        b.BackgroundTransparency = T.BlobAlpha
        b.Text = text
        b.TextColor3 = color
        b.Font = T.Font
        b.TextSize = 10
        b.Size = UDim2.new(0.2, -2, 1, 0)
        b.BorderSizePixel = 0
        b.LayoutOrder = lo
        b.Parent = footer
        addCorner(b, UDim.new(0, 4))
        addStroke(b, T)
        return b
    end
    self._invertBtn = makeFooterBtn("Invert", "Invert", T.Gold, 0)
    self._huesBtn = makeFooterBtn("Hues", "Hues", T.Gold, 1)
    self._reloadBtn = makeFooterBtn("Reload", "Reload", T.MutedGold, 2)
    self._cancelBtn = makeFooterBtn("Cancel", "Cancel", T.DarkGold, 3)
    self._applyBtn = makeFooterBtn("Apply", "Apply", T.Green, 4)

    table.insert(
        self._conns,
        self._closeBtn.Activated:Connect(function()
            self:Close()
        end)
    )

    table.insert(
        self._conns,
        self._cancelBtn.Activated:Connect(function()
            self:Close()
        end)
    )

    table.insert(
        self._conns,
        self._applyBtn.Activated:Connect(function()
            self:_apply()
        end)
    )

    table.insert(
        self._conns,
        self._invertBtn.Activated:Connect(function()
            self:_reverse()
        end)
    )

    -- Copy and Paste use the shared sequence clipboard.
    table.insert(
        self._conns,
        self._copyBtn.Activated:Connect(function()
            self:_copy()
        end)
    )
    table.insert(
        self._conns,
        self._pasteBtn.Activated:Connect(function()
            self:_paste()
        end)
    )
    table.insert(
        self._conns,
        self._codeBtn.Activated:Connect(function()
            self:_openCodePopup()
        end)
    )

    table.insert(
        self._conns,
        self._reloadBtn.Activated:Connect(function()
            self:_reload()
        end)
    )

    table.insert(
        self._conns,
        self._deleteBtn.Activated:Connect(function()
            self:_deleteSelected()
        end)
    )

    table.insert(
        self._conns,
        self._huesBtn.Activated:Connect(function()
            self:_smoothHues()
        end)
    )

    table.insert(
        self._conns,
        self._timeInput.FocusLost:Connect(function()
            self:_setStopTime(self._selectedIndex, tonumber(self._timeInput.Text))
        end)
    )

    local dragging = false
    local dragIdx = nil
    local dragMoved = false -- true once the mouse moved: a drag, not a click

    table.insert(
        self._conns,
        self._stopArea.InputBegan:Connect(function(input)
            if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
                return
            end
            local barWidth = self._barFrame.AbsoluteSize.X
            local barLeft = self._barFrame.AbsolutePosition.X
            local t = math.clamp((input.Position.X - barLeft) / barWidth, 0, 1)
            -- Deferred so a press on a stop starts its drag first.
            task.defer(function()
                if not dragging then
                    self:_addStopAt(t)
                end
            end)
        end)
    )

    table.insert(
        self._conns,
        self._barFrame.InputBegan:Connect(function(input)
            if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
                return
            end
            local barWidth = self._barFrame.AbsoluteSize.X
            local barLeft = self._barFrame.AbsolutePosition.X
            local t = math.clamp((input.Position.X - barLeft) / barWidth, 0, 1)
            task.defer(function()
                if not dragging then
                    self:_addStopAt(t)
                end
            end)
        end)
    )

    -- Hidden while dragging and near a stop: 0.03 is about a triangle's width over the
    -- bar (10 / 280 px).
    local GHOST_SNAP = 0.03
    local function isNearStop(t)
        for _, s in ipairs(self._stops) do
            if math.abs(s.time - t) < GHOST_SNAP then
                return true
            end
        end
        return false
    end
    local function updateGhost(input)
        if dragging then
            self._ghost.Visible = false
            return
        end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement then
            return
        end
        local barWidth = self._barFrame.AbsoluteSize.X
        local barLeft = self._barFrame.AbsolutePosition.X
        local t = math.clamp((input.Position.X - barLeft) / barWidth, 0, 1)
        if isNearStop(t) then
            self._ghost.Visible = false
        else
            self._ghost.Position = UDim2.new(t, 0, 0, 0)
            self._ghost.Visible = true
        end
    end
    table.insert(self._conns, self._barFrame.InputChanged:Connect(updateGhost))
    table.insert(
        self._conns,
        self._barFrame.MouseLeave:Connect(function()
            if not dragging then
                self._ghost.Visible = false
            end
        end)
    )
    table.insert(self._conns, self._stopArea.InputChanged:Connect(updateGhost))
    table.insert(
        self._conns,
        self._stopArea.MouseLeave:Connect(function()
            if not dragging then
                self._ghost.Visible = false
            end
        end)
    )

    table.insert(
        self._conns,
        UserInputService.InputChanged:Connect(function(input)
            if not dragging or not dragIdx or input.UserInputType ~= Enum.UserInputType.MouseMovement then
                return
            end
            local stop = self._stops[dragIdx]
            if not stop then
                dragging = false
                return
            end
            -- The first and last stops stay put.
            if dragIdx == 1 or dragIdx == #self._stops then
                return
            end
            local barWidth = self._barFrame.AbsoluteSize.X
            local barLeft = self._barFrame.AbsolutePosition.X
            local newT = math.clamp((input.Position.X - barLeft) / barWidth, 0, 1)
            dragMoved = true
            -- Re-sorted as it passes a neighbour, or the bar would draw it in its old
            -- slot.
            dragIdx = self:_moveStop(dragIdx, newT)
            self:_render()
            self:_firePreview()
        end)
    )

    table.insert(
        self._conns,
        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 and dragging then
                self._wasDrag = dragMoved -- _onStopClick skips a press that moved
                dragging = false
                dragIdx = nil
                self:_render()
            end
        end)
    )

    -- Wires a stop's press to start a drag, replacing any earlier connection. Open and
    -- _addStopAt call it.
    self._stopDragWirer = function(index)
        if index > #self._stopFrames then
            return
        end
        local sf = self._stopFrames[index]
        if sf.dragConn then
            sf.dragConn:Disconnect()
        end
        sf.dragConn = sf.btn.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = true
                dragMoved = false
                dragIdx = index
                self._selectedIndex = index
                self._ghost.Visible = false
                self:_renderStops()
            end
        end)
    end

    -- Panel drag: the cursor's delta is divided by UIScale.Scale (offsets are unscaled
    -- pixels).
    local panelDragging = false
    local dragStart, startPos, dragScale
    table.insert(
        self._conns,
        self._dragHandle.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 then
                panelDragging = true
                dragStart = i.Position
                startPos = self._panel.Position
                local sg = self._panel:FindFirstAncestorOfClass("ScreenGui")
                local us = sg and sg:FindFirstChildOfClass("UIScale")
                dragScale = (us and us.Scale) or 1
            end
        end)
    )
    table.insert(
        self._conns,
        self._dragHandle.InputEnded:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 then
                panelDragging = false
            end
        end)
    )
    table.insert(
        self._conns,
        UserInputService.InputChanged:Connect(function(i)
            if panelDragging and i.UserInputType == Enum.UserInputType.MouseMovement then
                local d = i.Position - dragStart
                -- From now on Open leaves the panel where it is
                -- (ColorGradientEditor:Open).
                self._placedByHand = true
                self._panel.Position = UDim2.new(
                    startPos.X.Scale,
                    startPos.X.Offset + d.X / dragScale,
                    startPos.Y.Scale,
                    startPos.Y.Offset + d.Y / dragScale
                )
            end
        end)
    )
end
