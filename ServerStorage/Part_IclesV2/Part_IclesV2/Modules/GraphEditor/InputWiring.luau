--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    InputWiring mixin: _wire registers the editor's input connections; the handlers for mouse down,
    drag, box select, pan and scroll; _clampRangeToKeypoints.
]]

local C = require(script.Parent.Constants)
local U = require(script.Parent.Util)

local UserInputService = game:GetService("UserInputService")
return function(GraphEditor)
    function GraphEditor:_wire()
        local c1 = UserInputService.InputBegan:Connect(function(input, gpe)
            if not self._panel.Visible or self._closing then
                return
            end
            if self._helpVisible then
                self:_hideHelp()
                return
            end
            -- Middle mouse / Alt+left for panning
            if
                input.UserInputType == Enum.UserInputType.MouseButton3
                and self:_mouseInGraph()
                and not self:_isMouseOverUI()
            then
                self._interactionState = "panning"
                self._panStartMouse = { self:_mouseNorm() }
                self._panStartView = { rangeMin = self._state.rangeMin, rangeMax = self._state.rangeMax }
                return
            end
            if
                input.UserInputType == Enum.UserInputType.MouseButton1
                and self:_mouseInGraph()
                and not self:_isMouseOverUI()
            then
                local alt = UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt)
                    or UserInputService:IsKeyDown(Enum.KeyCode.RightAlt)
                if alt then
                    self._interactionState = "panning"
                    self._panStartMouse = { self:_mouseNorm() }
                    self._panStartView = { rangeMin = self._state.rangeMin, rangeMax = self._state.rangeMax }
                    return
                end
                self:_onDown()
            end
            -- Delete / Backspace run before the gameProcessed check (outside a focused
            -- TextBox).
            if input.KeyCode == Enum.KeyCode.Delete or input.KeyCode == Enum.KeyCode.Backspace then
                if not self:_isTextBoxFocused() and self:_selectedCount() > 0 then
                    self:_delSelected()
                end
                return
            end
            if gpe then
                return
            end
            -- C / V copy and paste, no modifier.
            if input.KeyCode == Enum.KeyCode.C then
                self:_copyToClipboard()
            elseif input.KeyCode == Enum.KeyCode.V then
                self:_pasteFromClipboard()
            elseif input.KeyCode == Enum.KeyCode.Escape then
                -- Esc shuts what is open on top first: the view's menu, the edit panel,
                -- then the editor.
                local view = self._viewHandles
                if view and view.menu.isOpen() then
                    view.menu.close()
                elseif self._editPanelOpen then
                    self:_hideEditPanel()
                else
                    self:Close()
                end
            elseif self:_selectedCount() > 0 then
                local shift = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
                    or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
                -- Value nudges scale with the visible range so large-range graphs move by
                -- a visible amount.
                local rangeSpan = math.max(1, self._state.rangeMax - self._state.rangeMin)
                local vStep = (shift and 0.1 or 0.01) * rangeSpan
                local tStep = shift and 0.05 or 0.005
                local changed = false
                local kps = self._state.keypoints
                if input.KeyCode == Enum.KeyCode.Up or input.KeyCode == Enum.KeyCode.Down then
                    self:_pushUndo()
                    local dir = input.KeyCode == Enum.KeyCode.Up and 1 or -1
                    for idx in pairs(self._state.selection.indices) do
                        local kp = kps[idx]
                        if kp then
                            kp.value = U.round(kp.value + vStep * dir, 4)
                            changed = true
                        end
                    end
                elseif input.KeyCode == Enum.KeyCode.Left or input.KeyCode == Enum.KeyCode.Right then
                    self:_pushUndo()
                    local dir = input.KeyCode == Enum.KeyCode.Right and 1 or -1
                    for idx in pairs(self._state.selection.indices) do
                        if idx > 1 and idx < #kps then
                            local kp = kps[idx]
                            local lo = kps[idx - 1].time + 0.001
                            local hi = kps[idx + 1].time - 0.001
                            kp.time = U.round(U.clamp(kp.time + tStep * dir, lo, hi), 4)
                            changed = true
                        end
                    end
                end
                if changed then
                    local pri = self:_getPrimary()
                    if pri then
                        local kp = kps[pri]
                        if kp then
                            self:_autoExpandRange(kp.value, kp.envelope)
                        end
                    end
                    if self._editPanelOpen then
                        self:_updateEditPanelValues()
                        self:_positionEditPanel()
                    end
                    self:_redraw()
                    self:_tryPreview()
                    self:_showActionPopup("Nudged")
                end
            end
        end)
        local c2 = UserInputService.InputChanged:Connect(function(input)
            if not self._panel.Visible or self._closing then
                return
            end
            if input.UserInputType == Enum.UserInputType.MouseMovement then
                if self._getSimpDragging() then
                    self:_onSimpSliderInput(input.Position)
                elseif self._interactionState == "panning" then
                    self:_onPanMove()
                elseif self._interactionState == "box_selecting" then
                    self:_onBoxSelectMove()
                elseif self._interactionState ~= "idle" then
                    self._pendingDragMoved = true
                    self:_onDragMove()
                else
                    self:_updateGhost()
                end
            end
            if
                input.UserInputType == Enum.UserInputType.MouseWheel
                and self:_mouseInGraph()
                and not self:_isMouseOverUI()
            then
                self:_onScroll(input.Position.Z)
            end
        end)
        local c3 = UserInputService.InputEnded:Connect(function(input)
            if
                input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.MouseButton3
            then
                self._setSimpDragging(false)
                if self._pendingSingleSelect and not self._pendingDragMoved then
                    self:_selectSingle(self._pendingSingleSelect)
                    if self._editPanelOpen then
                        self:_updateEditPanelValues()
                        self:_positionEditPanel()
                    end
                    self:_redraw()
                end
                self._pendingSingleSelect = nil
                self._pendingDragMoved = false
                if self._interactionState == "box_selecting" then
                    self:_onBoxSelectEnd()
                elseif self._interactionState == "panning" then
                -- No toast for a pan.
                elseif self._interactionState ~= "idle" then
                    local pri = self:_getPrimary()
                    local kp = pri and self._state.keypoints[pri]
                    if kp and self._interactionState == "dragging_kp" then
                        self:_showActionPopup(string.format("Moved \xe2\x86\x92 T:%.3f V:%.3f", kp.time, kp.value))
                    elseif
                        kp
                        and (self._interactionState == "dragging_envTop" or self._interactionState == "dragging_envBot")
                    then
                        self:_showActionPopup(string.format("Env: %.3f", kp.envelope))
                    end
                end
                self._interactionState = "idle"
                self._dragStartNorm = nil
                self._dragStartKps = nil
                self._panStartView = nil
                self._panStartMouse = nil
                self._boxStart = nil
                self._boxRect.Visible = false
                if self._panel.Visible then
                    task.defer(function()
                        self:_updateGhost()
                    end)
                end
            end
        end)
        table.insert(self._conns, c1)
        table.insert(self._conns, c2)
        table.insert(self._conns, c3)
    end
    -- Mouse down: a hit starts its drag, empty space a box select. _pushUndo drops a
    -- snapshot equal to the last, so a click without a drag leaves no undo step.
    function GraphEditor:_onDown()
        local ht, hi = self:_findNearest()
        local shift = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
            or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
        -- Double-click detection
        if (ht == "kp" or ht == "envTop" or ht == "envBot") and hi then
            local now = os.clock()
            if self._lastClickIndex == hi and (now - self._lastClickTime) < C.DOUBLE_CLICK_TIME then
                self:_selectSingle(hi)
                self:_showEditPanel()
                if (ht == "envTop" or ht == "envBot") and self._eIn then
                    task.defer(function()
                        if self._editPanelOpen and self._eIn then
                            self._eIn:CaptureFocus()
                        end
                    end)
                end
                self:_redraw()
                self._lastClickTime = 0
                self._lastClickIndex = nil
                return
            end
            self._lastClickTime = now
            self._lastClickIndex = hi
        else
            self._lastClickTime = 0
            self._lastClickIndex = nil
        end
        if ht then
            if ht == "kp" then
                -- Shift on a selected keypoint removes it (no drag); Shift on another
                -- adds it and drags. A plain click on a selected keypoint keeps the
                -- selection and selects it alone on release if nothing moved; a plain
                -- click elsewhere selects only it.
                local enterDrag = true
                if shift then
                    if self:_isSelected(hi) then
                        self:_toggleSelectIndex(hi)
                        enterDrag = false
                    else
                        self:_toggleSelectIndex(hi)
                    end
                elseif self:_isSelected(hi) and self:_selectedCount() > 1 then
                    self._pendingSingleSelect = hi
                elseif not self:_isSelected(hi) then
                    self:_selectSingle(hi)
                end
                if enterDrag then
                    self._state.selection.primary = hi
                end
                if self._editPanelOpen then
                    self:_updateEditPanelValues()
                    self:_positionEditPanel()
                end
                self:_pushUndo()
                if enterDrag then
                    self._interactionState = "dragging_kp"
                    self._dragStartNorm = { self:_mouseNorm() }
                    self._dragStartKps = {}
                    for idx in pairs(self._state.selection.indices) do
                        local kp = self._state.keypoints[idx]
                        if kp then
                            self._dragStartKps[idx] = { time = kp.time, value = kp.value }
                        end
                    end
                end
            elseif ht == "envTop" or ht == "envBot" then
                self:_selectSingle(hi)
                if self._editPanelOpen then
                    self:_updateEditPanelValues()
                    self:_positionEditPanel()
                end
                self:_pushUndo()
                self._interactionState = "dragging_" .. ht
                self._dragStartNorm = { self:_mouseNorm() }
            elseif ht == "handleOut" or ht == "handleIn" then
                self:_selectSingle(hi)
                self:_pushUndo()
                -- A handle dragged by hand is the user's: Smooth stops laying them.
                self:_releaseSmooth()
                self._interactionState = "dragging_" .. ht
                self._dragStartNorm = { self:_mouseNorm() }
            end
            self._ghostDot.Visible = false
            self._ghostLineL.Visible = false
            self._ghostLineR.Visible = false
            self._tooltip.Visible = false
            self:_redraw()
            return
        end
        -- Empty space: close the floating panels, then box-select.
        if self._editPanelOpen then
            self:_hideEditPanel()
        end
        if self._simpPanel and self._simpPanel.Visible then
            self._simpPanel.Visible = false
        end
        self._ghostDot.Visible = false
        self._ghostLineL.Visible = false
        self._ghostLineR.Visible = false
        self._tooltip.Visible = false
        self._interactionState = "box_selecting"
        self._boxStart = { self:_mouseNorm() }
        self._boxRect.Visible = true
    end
    function GraphEditor:_onDragMove()
        local s = self._state
        local kps = s.keypoints
        local nx, rawNy = self:_mouseNorm()
        local ny = U.clamp(rawNy, 0, 1)
        local time, value = self:_normToData(nx, ny)
        -- Ctrl snaps Time to 0.1 and Value to a round step (U.snapValue), before the
        -- per-drag branches so handle drags get it too; Shift locks an axis in a keypoint
        -- drag.
        local ctrlHeld = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
            or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
        if ctrlHeld then
            time = U.snapTime(time)
            value = U.snapValue(value, s.rangeMin, s.rangeMax)
        end
        if self._interactionState == "dragging_kp" then
            if self._dragStartNorm and self._dragStartKps then
                local startTime, startValue = self:_normToData(self._dragStartNorm[1], self._dragStartNorm[2])
                local deltaTime = time - startTime
                -- The mouse may leave the graph: the value clamp below stops the keypoint
                -- at the edge, so a keypoint grabbed off-centre still reaches rangeMin /
                -- rangeMax.
                local _, freeValue = self:_normToData(nx, rawNy)
                local deltaValue = freeValue - startValue
                local shiftHeld = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
                    or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
                if shiftHeld then
                    local dx = math.abs(nx - self._dragStartNorm[1])
                    local dy = math.abs(ny - self._dragStartNorm[2])
                    if dx > dy then
                        deltaValue = 0
                    else
                        deltaTime = 0
                    end
                end
                -- Each selected keypoint keeps value +/- its envelope inside the range:
                -- the drag clamps to the tightest delta among them.
                local maxDeltaUp = math.huge
                local maxDeltaDown = -math.huge
                for idx, startPos in pairs(self._dragStartKps) do
                    local kp = kps[idx]
                    if kp then
                        local env = kp.envelope or 0
                        local up = s.rangeMax - startPos.value - env
                        local down = s.rangeMin - startPos.value + env
                        if up < maxDeltaUp then
                            maxDeltaUp = up
                        end
                        if down > maxDeltaDown then
                            maxDeltaDown = down
                        end
                    end
                end
                if maxDeltaUp < maxDeltaDown then
                    maxDeltaUp, maxDeltaDown = maxDeltaDown, maxDeltaUp
                end -- an impossible constraint
                deltaValue = math.clamp(deltaValue, maxDeltaDown, maxDeltaUp)
                for idx, startPos in pairs(self._dragStartKps) do
                    local kp = kps[idx]
                    if kp then
                        local newTime = startPos.time + deltaTime
                        local newValue = startPos.value + deltaValue
                        -- Ctrl snaps the keypoint itself onto the grid, kept inside the
                        -- view.
                        if ctrlHeld then
                            local env = kp.envelope or 0
                            newValue = U.clamp(
                                U.snapValue(newValue, s.rangeMin, s.rangeMax),
                                s.rangeMin + env,
                                s.rangeMax - env
                            )
                        end

                        if idx == 1 then
                            newTime = 0
                        elseif idx == #kps then
                            newTime = 1
                        else
                            newTime = U.clamp(newTime, 0, 1)
                        end
                        kp.time = U.round(newTime, 4)
                        kp.value = U.round(newValue, 4)
                    end
                end
                if self:_selectedCount() == 1 then
                    local pri = self:_getPrimary()
                    if pri and pri > 1 and pri < #kps then
                        local kp = kps[pri]
                        local moved = true
                        while moved do
                            moved = false
                            if pri > 1 and kp.time < kps[pri - 1].time then
                                kps[pri], kps[pri - 1] = kps[pri - 1], kps[pri]
                                pri = pri - 1
                                moved = true
                            elseif pri < #kps and kp.time > kps[pri + 1].time then
                                kps[pri], kps[pri + 1] = kps[pri + 1], kps[pri]
                                pri = pri + 1
                                moved = true
                            end
                            if pri <= 1 or pri >= #kps then
                                break
                            end
                        end
                        self._state.selection = { indices = { [pri] = true }, primary = pri }
                        self._dragStartKps = {
                            [pri] = self._dragStartKps[next(self._dragStartKps)]
                                or { time = kp.time, value = kp.value }
                        }
                    end
                else
                    -- Re-sort when a keypoint crossed a neighbour.
                    local needsSort = false
                    for i = 1, #kps - 1 do
                        if kps[i].time > kps[i + 1].time then
                            needsSort = true
                            break
                        end
                    end
                    if needsSort then
                        -- Selection and drag starts follow their keypoints through the
                        -- sort.
                        local selRefs = {}
                        local priRef = s.selection.primary and kps[s.selection.primary]
                        for idx in pairs(s.selection.indices) do
                            local kp = kps[idx]
                            if kp then
                                selRefs[kp] = self._dragStartKps[idx]
                            end
                        end
                        table.sort(kps, function(a, b)
                            return a.time < b.time
                        end)
                        local newSel = { indices = {}, primary = nil }
                        local newDragStart = {}
                        for i, kp in ipairs(kps) do
                            if selRefs[kp] then
                                newSel.indices[i] = true
                                if kp == priRef then
                                    newSel.primary = i
                                end
                                newDragStart[i] = selRefs[kp]
                            end
                        end
                        if not newSel.primary then
                            newSel.primary = next(newSel.indices)
                        end
                        self._state.selection = newSel
                        self._dragStartKps = newDragStart
                    end
                end
                -- Time changes can leave handles past their neighbours: re-clamp all.
                self:_reclampAllHandles()
            end
        elseif self._interactionState == "dragging_envTop" or self._interactionState == "dragging_envBot" then
            local pri = self:_getPrimary()
            local kp = pri and kps[pri]
            if kp then
                -- The envelope is one symmetric value, so it clamps to the tighter bound
                -- whichever side is dragged; the mouse clamp alone leaves rounding
                -- slivers that the band's slope magnifies.
                local topBound = math.max(0, self._state.rangeMax - kp.value)
                local botBound = math.max(0, kp.value - self._state.rangeMin)
                local maxEnv = math.min(topBound, botBound)
                local raw = (self._interactionState == "dragging_envTop") and (value - kp.value) or (kp.value - value)
                kp.envelope = U.round(U.clamp(raw, 0, maxEnv), 4)
            end
        elseif self._interactionState == "dragging_handleOut" or self._interactionState == "dragging_handleIn" then
            local pri = self:_getPrimary()
            local kp = pri and kps[pri]
            if kp then
                -- Handle X stays within its neighbour's time so the bezier is a function
                -- of time; with sync on, within the mirrored side's gap too.
                local nxtT = (pri < #kps) and kps[pri + 1].time or 1
                local prvT = (pri > 1) and kps[pri - 1].time or 0
                local rightGap = nxtT - kp.time
                local leftGap = kp.time - prvT
                -- With sync on the mirrored handle's Y is -Y, so |Y| clamps to the
                -- tighter headroom.
                local topHead = math.max(0, s.rangeMax - kp.value)
                local botHead = math.max(0, kp.value - s.rangeMin)
                local isOut = (self._interactionState == "dragging_handleOut")
                local rawX = isOut and (time - kp.time) or -(time - kp.time) -- positive on both sides
                local rawY = value - kp.value
                -- An endpoint has one side only, so sync has nothing to mirror and its
                -- two-sided clamp would pin the handle at 0: sync is off for endpoint
                -- drags.
                local effectiveSync = s.syncHandles and pri > 1 and pri < #kps
                local maxX = isOut and rightGap or leftGap
                if effectiveSync then
                    maxX = math.max(0, math.min(rightGap, leftGap))
                    local maxY = math.min(topHead, botHead)
                    rawY = math.clamp(rawY, -maxY, maxY)
                end
                -- X floors at MIN_HANDLE_FRAC so the handle can be grabbed apart from its
                -- keypoint; a tighter gap pins it at maxX.
                local minX = math.min(C.MIN_HANDLE_FRAC, math.max(0, maxX))
                local clampedX = U.round(math.clamp(rawX, minX, math.max(0, maxX)), 4)
                local clampedY = U.round(rawY, 4)
                if isOut then
                    kp.handleOutX = clampedX
                    kp.handleOutY = clampedY
                    if effectiveSync then
                        kp.handleInX = -clampedX
                        kp.handleInY = -clampedY
                    end
                else
                    kp.handleInX = -clampedX
                    kp.handleInY = clampedY
                    if effectiveSync then
                        kp.handleOutX = clampedX
                        kp.handleOutY = -clampedY
                    end
                end
            end
        end
        if self._editPanelOpen then
            self:_updateEditPanelValues()
            self:_positionEditPanel()
        end
        self:_redraw()
        self:_tryPreview()
    end
    function GraphEditor:_onBoxSelectMove()
        if not self._boxStart then
            return
        end
        local nx, ny = self:_mouseNorm()
        local bsx, bsy = self._boxStart[1], self._boxStart[2]
        local minX, maxX = math.min(bsx, nx), math.max(bsx, nx)
        local minY, maxY = math.min(bsy, ny), math.max(bsy, ny)
        self._boxRect.Position = UDim2.new(minX, 0, minY, 0)
        self._boxRect.Size = UDim2.new(maxX - minX, 0, maxY - minY, 0)
    end
    function GraphEditor:_onBoxSelectEnd()
        if not self._boxStart then
            return
        end
        local nx, ny = self:_mouseNorm()
        local bsx, bsy = self._boxStart[1], self._boxStart[2]
        local dx = math.abs(nx - bsx)
        local dy = math.abs(ny - bsy)
        if dx < C.BOX_SELECT_THRESHOLD and dy < C.BOX_SELECT_THRESHOLD then
            local time, value = self:_normToData(bsx, bsy)
            time = U.clamp(time, 0, 1)
            self:_addKp(U.round(time, 4), U.round(value, 4))
        else
            local minX, maxX = math.min(bsx, nx), math.max(bsx, nx)
            local minY, maxY = math.min(bsy, ny), math.max(bsy, ny)
            local shift = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
                or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
            if not shift then
                self:_clearSelection()
            end
            for i, kp in ipairs(self._state.keypoints) do
                local knx, kny = self:_kpToNorm(kp)
                if knx >= minX and knx <= maxX and kny >= minY and kny <= maxY then
                    self._state.selection.indices[i] = true
                    if not self._state.selection.primary then
                        self._state.selection.primary = i
                    end
                end
            end
            self:_redraw()
        end
        self._boxRect.Visible = false
    end
    -- Y pan (time is fixed to 0..1): the value under the cursor follows it 1:1, then the
    -- range clamps to the data.
    function GraphEditor:_onPanMove()
        if not self._panStartMouse or not self._panStartView then
            return
        end
        local _, ny = self:_mouseNorm()
        local dy = ny - self._panStartMouse[2]
        local startRange = self._panStartView.rangeMax - self._panStartView.rangeMin
        local shift = dy * startRange
        self._state.rangeMin = self._panStartView.rangeMin + shift
        self._state.rangeMax = self._panStartView.rangeMax + shift
        self:_clampRangeToKeypoints()
        self._rMinIn.Text = string.format("%.3g", self._state.rangeMin)
        self._rMaxIn.Text = string.format("%.3g", self._state.rangeMax)
        self:_redraw()
    end
    -- Y zoom about the cursor, 0.85 or 1/0.85 per step, keeping the value under the
    -- cursor in place; the range then clamps so the data plus 5% stays visible.
    function GraphEditor:_onScroll(dir)
        local nx, ny = self:_mouseNorm()
        local _, cursorValue = self:_normToData(nx, ny)
        local s = self._state
        local range = math.max(0.001, s.rangeMax - s.rangeMin)
        local factor = dir > 0 and 0.85 or (1 / 0.85)
        local newRange = range * factor
        local cursorFrac = (cursorValue - s.rangeMin) / range
        s.rangeMin = cursorValue - cursorFrac * newRange
        s.rangeMax = cursorValue + (1 - cursorFrac) * newRange
        self:_clampRangeToKeypoints()
        self._rMinIn.Text = string.format("%.3g", s.rangeMin)
        self._rMaxIn.Text = string.format("%.3g", s.rangeMax)
        self:_showActionPopup(string.format("Range: %.3g \xe2\x80\x93 %.3g", s.rangeMin, s.rangeMax))
        self:_redraw()
    end
    function GraphEditor:_clampRangeToKeypoints()
        local s = self._state
        local lo, hi = math.huge, -math.huge
        for _, kp in ipairs(s.keypoints) do
            lo = math.min(lo, kp.value - kp.envelope)
            hi = math.max(hi, kp.value + kp.envelope)
        end
        if lo < math.huge then
            local pad = math.max(0.1, (hi - lo) * 0.05)
            if s.rangeMin > lo - pad then
                s.rangeMin = lo - pad
            end
            if s.rangeMax < hi + pad then
                s.rangeMax = hi + pad
            end
        end
    end
end
