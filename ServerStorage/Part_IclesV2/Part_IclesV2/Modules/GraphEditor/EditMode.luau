--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    EditMode mixin: the ghost and hover tooltip, the action toast, the keypoint edit panel and its
    inputs (time, value, envelope, range, segments, Env +), the panel scale and the panel drag.
]]

local C = require(script.Parent.Constants)
local U = require(script.Parent.Util)

local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

return function(GraphEditor)
    function GraphEditor:_updateGhost()
        self._ghostDot.Visible = false
        self._ghostLineL.Visible = false
        self._ghostLineR.Visible = false
        self._tooltip.Visible = false
        -- Last frame's bezier ghost segments go first; the early exits below would leave
        -- them up.
        U.poolReleaseAll(self._ghostLinePool)

        if not self._panel.Visible or not self:_mouseInGraph() or self:_isMouseOverUI() then
            return
        end
        self._uiScale = self:_getUIScale()
        local s = self._state
        if #s.keypoints < 2 then
            return
        end
        local ht, hi = self:_findNearest()

        -- Tooltip on the hovered keypoint.
        if ht == "kp" and hi then
            local kp = s.keypoints[hi]
            if kp then
                local knx, kny = self:_kpToNorm(kp)
                local tipText = string.format("Time: %.3f  Value: %.3f", kp.time, kp.value)
                if s.envelopeEnabled and kp.envelope > 0 then
                    tipText = tipText .. string.format("  Env: %.3f", kp.envelope)
                end
                self._tipLabel.Text = tipText
                self._tooltip.Position = UDim2.new(knx, 0, kny, -14)
                self._tooltip.Visible = true
            end
            return
        end

        if ht then
            return
        end

        -- Ghost of the keypoint a click would add.
        local nx, ny = self:_mouseNorm()
        local gTime, gValue = self:_normToData(nx, ny)
        gTime = U.clamp(gTime, 0, 1)
        local gnx, gny = U.dataToNorm(self._view, gTime, gValue, s.rangeMin, s.rangeMax)
        gnx = U.clamp(gnx, 0, 1)
        gny = U.clamp(gny, 0, 1)

        local kps = s.keypoints
        local gf = self._ghostFrame
        local absW, absH = gf.AbsoluteSize.X, gf.AbsoluteSize.Y
        if absW < 1 or absH < 1 then
            return
        end

        -- Neighbours by binary search.
        local li, ri
        local lo, hi2 = 1, #kps
        while lo <= hi2 do
            local mid = math.floor((lo + hi2) / 2)
            if kps[mid].time <= gTime then
                li = mid
                lo = mid + 1
            else
                hi2 = mid - 1
            end
        end
        lo, hi2 = 1, #kps
        while lo <= hi2 do
            local mid = math.floor((lo + hi2) / 2)
            if kps[mid].time >= gTime then
                ri = mid
                hi2 = mid - 1
            else
                lo = mid + 1
            end
        end

        if not li then
            li = 1
        end
        if not ri then
            ri = #kps
        end

        if s.handlesEnabled and li and ri and li ~= ri then
            -- Bezier ghost: the handles _initH would give the new keypoint (a third of
            -- each neighbouring segment, along the line through the neighbours), with the
            -- neighbours' handles as they are, so the ghost matches the real insert.
            local liKp, riKp = kps[li], kps[ri]
            local dtI = (gTime - liKp.time) / 3
            local dtO = (riKp.time - gTime) / 3
            local d = riKp.time - liKp.time
            local tan = (d > 0) and ((riKp.value - liKp.value) / d) or 0
            local gHix, gHiy = -dtI, -tan * dtI
            local gHox, gHoy = dtO, tan * dtO

            local segs = math.max(8, math.floor(C.BEZIER_SEGS / 2))
            local function drawBezSeg(p0x, p0y, p1x, p1y, p2x, p2y, p3x, p3y)
                local pnx, pny = U.dataToNorm(self._view, p0x, p0y, s.rangeMin, s.rangeMax)
                for si = 1, segs do
                    local t = si / segs
                    local cx = U.cubicBez(t, p0x, p1x, p2x, p3x)
                    local cy = U.cubicBez(t, p0y, p1y, p2y, p3y)
                    local cnx, cny = U.dataToNorm(self._view, cx, cy, s.rangeMin, s.rangeMax)
                    local r = { U.clipLine(pnx, pny, cnx, cny) }
                    if r[1] then
                        local line = U.poolAcquire(self._ghostLinePool, gf)
                        U.setupLine(
                            line,
                            r[1],
                            r[2],
                            r[3],
                            r[4],
                            self._T.MutedGold,
                            1,
                            C.GHOST_LINE_ALPHA,
                            absW,
                            absH,
                            self._uiScale
                        )
                    end
                    pnx, pny = cnx, cny
                end
            end
            drawBezSeg(
                liKp.time,
                liKp.value,
                liKp.time + liKp.handleOutX,
                liKp.value + liKp.handleOutY,
                gTime + gHix,
                gValue + gHiy,
                gTime,
                gValue
            )
            drawBezSeg(
                gTime,
                gValue,
                gTime + gHox,
                gValue + gHoy,
                riKp.time + riKp.handleInX,
                riKp.value + riKp.handleInY,
                riKp.time,
                riKp.value
            )
            self._ghostLineL.Visible = false
            self._ghostLineR.Visible = false
        else
            -- Linear mode, or no neighbour pair: the straight ghost lines.
            if li then
                local lnx, lny = self:_kpToNorm(kps[li])
                lny = U.clamp(lny, 0, 1)
                if
                    U.setupLine(
                        self._ghostLineL,
                        lnx,
                        lny,
                        gnx,
                        gny,
                        self._T.MutedGold,
                        1,
                        C.GHOST_LINE_ALPHA,
                        absW,
                        absH,
                        self._uiScale
                    )
                then
                    self._ghostLineL.Visible = true
                end
            end
            if ri and ri ~= li then
                local rnx, rny = self:_kpToNorm(kps[ri])
                rny = U.clamp(rny, 0, 1)
                if
                    U.setupLine(
                        self._ghostLineR,
                        gnx,
                        gny,
                        rnx,
                        rny,
                        self._T.MutedGold,
                        1,
                        C.GHOST_LINE_ALPHA,
                        absW,
                        absH,
                        self._uiScale
                    )
                then
                    self._ghostLineR.Visible = true
                end
            end
        end

        self._ghostDot.Position = UDim2.new(gnx, 0, gny, 0)
        self._ghostDot.Visible = true
    end

    -- A short toast at the top right of the plot: the text fades over 1.2 s and the label
    -- hides at 1.5 s, unless a newer toast took the slot.
    function GraphEditor:_showActionPopup(text)
        local label = self._actionLabel
        if not label then
            return
        end
        label.Text = text or ""
        label.Visible = true
        label.TextTransparency = 0
        TweenService:Create(label, C.ACTION_FADE_TWEEN, { TextTransparency = 1 }):Play()
        task.delay(1.5, function()
            if label.Text == text then
                label.Visible = false
            end
        end)
    end

    function GraphEditor:_showEditPanel()
        local pri = self:_getPrimary()
        if not pri or not self._state.keypoints[pri] then
            return
        end

        self._editPanelOpen = true
        self:_layoutEditPanel()
        self:_updateEditPanelValues()
        self:_positionEditPanel()
        self._editPanel.Visible = true
    end

    function GraphEditor:_hideEditPanel()
        self._editPanelOpen = false
        self._editPanel.Visible = false
        -- A hidden-but-focused TextBox keeps swallowing keystrokes; release all three
        -- inputs.
        if self._tIn and self._tIn:IsFocused() then
            self._tIn:ReleaseFocus()
        end
        if self._vIn and self._vIn:IsFocused() then
            self._vIn:ReleaseFocus()
        end
        if self._eIn and self._eIn:IsFocused() then
            self._eIn:ReleaseFocus()
        end
    end

    function GraphEditor:_updateEditPanelValues()
        local pri = self:_getPrimary()
        if not pri or not self._state.keypoints[pri] then
            return
        end
        local kp = self._state.keypoints[pri]

        self._tIn.Text = string.format("%.4g", kp.time)
        self._vIn.Text = string.format("%.4g", kp.value)
        self._eIn.Text = string.format("%.4g", kp.envelope)
    end

    function GraphEditor:_positionEditPanel()
        local pri = self:_getPrimary()
        if not pri then
            return
        end
        local kp = self._state.keypoints[pri]
        if not kp then
            return
        end

        local nx, ny = self:_kpToNorm(kp)
        local L = self._layout
        local gfW = L.panelW - L.side * 2
        local daW = gfW - C.DRAW_PAD.left - C.DRAW_PAD.right
        local daH = self._gH - C.DRAW_PAD.top - C.DRAW_PAD.bottom
        local px = L.side + C.DRAW_PAD.left + nx * daW
        local py = self._gY + C.DRAW_PAD.top + ny * daH

        local panelH = self._editPanelFullH or 60
        local targetX = px - C.EDITPANEL_W / 2
        local targetY = py + 14

        targetX = U.clamp(targetX, 8, L.panelW - C.EDITPANEL_W - 8)
        targetY = U.clamp(targetY, self._gY + 2, L.panelH - panelH - L.statusH - 4)
        self._editPanel.Position = UDim2.new(0, targetX, 0, targetY)

        local caretX = px - targetX
        caretX = U.clamp(caretX, 10, C.EDITPANEL_W - 10)
        self._editCaret.Position = UDim2.new(0, caretX, 0, -2)
    end

    -- The first and last keypoints stay at 0 and 1, so time edits there are ignored.
    -- Neighbours keep 0.001 apart; with no room left between them the edit is rejected.
    function GraphEditor:_onTimeIn()
        local s = self._state
        local pri = self:_getPrimary()
        if not pri then
            return
        end
        local kp = s.keypoints[pri]
        if not kp then
            return
        end
        local n = tonumber(self._tIn.Text)
        if not n or pri == 1 or pri == #s.keypoints then
            if not n and self._tIn.Text ~= "" then
                self._tIn.TextColor3 = self._T.Red
                task.delay(0.5, function()
                    if self._tIn then
                        self._tIn.TextColor3 = self._T.BrightGold
                    end
                end)
            end
            return
        end
        local lo = s.keypoints[pri - 1].time + 0.001
        local hi = s.keypoints[pri + 1].time - 0.001
        if hi <= lo then
            return
        end
        self:_pushUndo()
        kp.time = U.round(U.clamp(n, lo, hi), 4)
        -- Re-clamp handles so the curve stays a function of time
        -- (Rendering._reclampHandles).
        self:_reclampHandles(pri)
        if self._editPanelOpen then
            self:_updateEditPanelValues()
            self:_positionEditPanel()
        end
        self:_redraw()
        self:_tryPreview()
    end

    function GraphEditor:_onValIn()
        local pri = self:_getPrimary()
        if not pri then
            return
        end
        local kp = self._state.keypoints[pri]
        if not kp then
            return
        end
        local n = tonumber(self._vIn.Text)
        if not n then
            self._vIn.TextColor3 = self._T.Red
            task.delay(0.5, function()
                if self._vIn then
                    self._vIn.TextColor3 = self._T.BrightGold
                end
            end)
            return
        end
        self:_pushUndo()
        -- Handle Y offsets shift by the opposite of the value change, so the handle ends
        -- stay put.
        local dv = n - kp.value
        kp.value = U.round(n, 4)
        if kp.handleInY then
            kp.handleInY = U.round(kp.handleInY - dv, 4)
        end
        if kp.handleOutY then
            kp.handleOutY = U.round(kp.handleOutY - dv, 4)
        end
        self:_autoExpandRange(kp.value, kp.envelope)
        if self._editPanelOpen then
            self:_updateEditPanelValues()
            self:_positionEditPanel()
        end
        self:_redraw()
        self:_tryPreview()
    end

    function GraphEditor:_onEnvIn()
        local pri = self:_getPrimary()
        if not pri then
            return
        end
        local kp = self._state.keypoints[pri]
        if not kp then
            return
        end
        local n = tonumber(self._eIn.Text)
        if not n then
            self._eIn.TextColor3 = self._T.Red
            task.delay(0.5, function()
                if self._eIn then
                    self._eIn.TextColor3 = self._T.BrightGold
                end
            end)
            return
        end
        self:_pushUndo()
        kp.envelope = math.max(0, U.round(n, 4))
        self:_autoExpandRange(kp.value, kp.envelope)
        if self._editPanelOpen then
            self:_updateEditPanelValues()
            self:_positionEditPanel()
        end
        self:_redraw()
        self:_tryPreview()
    end

    function GraphEditor:_onRange()
        local lo, hi = tonumber(self._rMinIn.Text), tonumber(self._rMaxIn.Text)
        if lo and hi and hi > lo then
            self._state.rangeMin = lo
            self._state.rangeMax = hi
            self:_redraw()
            if self._editPanelOpen then
                self:_positionEditPanel()
            end
        else
            -- Both inputs flash on a failed parse or an inverted range.
            if self._rMinIn then
                local orig = self._rMinIn.TextColor3
                self._rMinIn.TextColor3 = Color3.fromRGB(255, 80, 80)
                task.delay(0.35, function()
                    if self._rMinIn and self._rMinIn.Parent then
                        self._rMinIn.TextColor3 = orig
                    end
                end)
            end
            if self._rMaxIn then
                local orig = self._rMaxIn.TextColor3
                self._rMaxIn.TextColor3 = Color3.fromRGB(255, 80, 80)
                task.delay(0.35, function()
                    if self._rMaxIn and self._rMaxIn.Parent then
                        self._rMaxIn.TextColor3 = orig
                    end
                end)
            end
        end
    end

    -- Bake writes segments + 1 keypoints and a NumberSequence holds 20, so segments <= 19.
    function GraphEditor:_onSegmentsIn()
        local count = tonumber(self._segIn.Text)
        if count then
            self._state.segments = math.clamp(math.floor(count), 2, 19)
        end
        self._segIn.Text = tostring(self._state.segments)
    end

    -- Env +: adds the typed amount (negative shrinks, clamped at 0) to every keypoint's
    -- envelope as one undo step, widens the range to fit and shows the envelope.
    function GraphEditor:_onAddEnvelope()
        local txt = self._envAddIn.Text
        if not txt or txt == "" then
            return
        end
        local n = tonumber(txt)
        if not n then
            self._envAddIn.TextColor3 = self._T.Red
            task.delay(0.5, function()
                if self._envAddIn then
                    self._envAddIn.TextColor3 = self._T.BrightGold
                end
            end)
            return
        end
        if n == 0 then
            self._envAddIn.Text = ""
            return
        end
        self:_pushUndo()
        local s = self._state
        for _, kp in ipairs(s.keypoints) do
            kp.envelope = U.round(math.max(0, (kp.envelope or 0) + n), 4)
            self:_autoExpandRange(kp.value, kp.envelope)
        end
        if n > 0 and not s.envelopeEnabled then
            s.envelopeEnabled = true
            self:_syncUIToState()
        end
        self._envAddIn.Text = ""
        self:_redraw()
        self:_tryPreview()
        self:_showActionPopup(string.format("Env %+.3g", n))
    end

    -- Saved panel scale (plugin setting "GraphEditorScale"), clamped to the slider range;
    -- defaults to 1.
    function GraphEditor:_savedPanelScale()
        local saved = self._plugin and tonumber(self._plugin:GetSetting("GraphEditorScale"))
        if not saved then
            return 1
        end
        return math.clamp(saved, C.PANEL_SCALE_MIN, C.PANEL_SCALE_MAX)
    end

    -- Header slider release: apply, persist, and redraw (line widths depend on the
    -- scale).
    function GraphEditor:_setPanelScale(scale)
        if not self._panelScale then
            return
        end
        self._panelScale.Scale = scale * C.PANEL_BASE_SCALE
        if self._plugin then
            pcall(function()
                self._plugin:SetSetting("GraphEditorScale", scale)
            end)
        end
        self:_redraw()
    end

    -- Panel drag: cursor delta divided by the ancestors' UIScale (not the panel's own:
    -- Position is in the parent's space), read when the drag begins.
    function GraphEditor:_makeDrag(frame, handle)
        local drag, ds, sp, scale = false, nil, nil, 1
        handle.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 then
                drag = true
                ds = i.Position
                sp = frame.Position
                scale = self:_getOuterUIScale()
            end
        end)
        handle.InputEnded:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 then
                drag = false
            end
        end)
        local c1 = UserInputService.InputChanged:Connect(function(i)
            if drag and i.UserInputType == Enum.UserInputType.MouseMovement then
                local d = i.Position - ds
                frame.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X / scale, sp.Y.Scale, sp.Y.Offset + d.Y / scale)
            end
        end)
        local c2 = UserInputService.InputEnded:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 then
                drag = false
            end
        end)
        table.insert(self._conns, c1)
        table.insert(self._conns, c2)
    end
end
