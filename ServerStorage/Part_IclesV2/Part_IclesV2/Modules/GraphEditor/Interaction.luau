--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Interaction mixin: clipboard, selection, coordinates, hit testing, range fitting, live preview,
    the bake to a sequence, the bezier data and Invert. Input wiring is in InputWiring, the edit panel
    in EditMode.
]]

local C = require(script.Parent.Constants)
local U = require(script.Parent.Util)
local Widgets = require(script.Parent.Parent.UIBuilder.Widgets)

local UserInputService = game:GetService("UserInputService")

return function(GraphEditor)
    function GraphEditor:SetClipboardCallbacks(onCopy, onGetClip)
        self._onCopy = onCopy
        self._onGetClip = onGetClip
        self:_updatePasteBtn()
    end

    function GraphEditor:_copyToClipboard()
        if not self._onCopy then
            return
        end
        local s = self._state
        local clipData = {
            keypoints = self:_snapshotKps(),
            rangeMin = s.rangeMin,
            rangeMax = s.rangeMax,
            handlesEnabled = s.handlesEnabled,
            envelopeEnabled = s.envelopeEnabled,
            propName = s.propName
        }
        self._onCopy(clipData)
        self:_updatePasteBtn()
        self:_flashCopied()
    end

    -- Feedback for a copy: the header's Copy button turns green for a moment. A view
    -- without that button replaces this method.
    function GraphEditor:_flashCopied()
        self._copyBtn.TextColor3 = self._T.Green
        task.delay(0.4, function()
            if self._copyBtn then
                self._copyBtn.TextColor3 = self._T.Gold
            end
        end)
    end

    -- Values, envelopes and handle Y map from the clipboard's range into this editor's;
    -- times and handle X stay. Missing handle Y reads as 0 (a clip of a linear graph has
    -- none).
    function GraphEditor:_pasteFromClipboard()
        if not self._onGetClip then
            return
        end
        local clip = self._onGetClip()
        if not clip or not clip.keypoints or #clip.keypoints < 2 then
            return
        end

        self:_pushUndo()
        local s = self._state
        local srcRange = clip.rangeMax - clip.rangeMin
        local dstRange = s.rangeMax - s.rangeMin

        s.keypoints = {}
        for _, kp in ipairs(clip.keypoints) do
            local normalizedVal = (srcRange > 0) and ((kp.value - clip.rangeMin) / srcRange) or 0
            local scaledVal = s.rangeMin + normalizedVal * dstRange
            local normalizedEnv = (srcRange > 0) and (kp.envelope / srcRange) or 0
            local scaledEnv = normalizedEnv * dstRange
            local normalizedHInY = (srcRange > 0) and ((kp.handleInY or 0) / srcRange) or 0
            local normalizedHOutY = (srcRange > 0) and ((kp.handleOutY or 0) / srcRange) or 0

            table.insert(s.keypoints, {
                time = kp.time,
                value = scaledVal,
                envelope = math.abs(scaledEnv),
                handleInX = kp.handleInX,
                handleInY = normalizedHInY * dstRange,
                handleOutX = kp.handleOutX,
                handleOutY = normalizedHOutY * dstRange
            })
        end

        s.handlesEnabled = clip.handlesEnabled or false
        -- A clip without envelopeEnabled shows the envelope only when its keypoints carry
        -- one.
        if clip.envelopeEnabled ~= nil then
            s.envelopeEnabled = clip.envelopeEnabled == true
        else
            local hasEnv = false
            for _, kp in ipairs(s.keypoints) do
                if kp.envelope and kp.envelope > 1e-4 then
                    hasEnv = true
                    break
                end
            end
            s.envelopeEnabled = hasEnv
        end
        self._handlesEverEnabled = s.handlesEnabled
        self:_syncUIToState()
        self:_clearSelection()
        self:_hideEditPanel()
        self:_layoutEditPanel()
        self:_adaptRange()
        self:_redraw()
        self:_tryPreview()
    end

    function GraphEditor:_updatePasteBtn()
        if not self._pasteBtn then
            return
        end
        local hasClip = self._onGetClip and self._onGetClip() ~= nil
        self:_paintHeaderButton(self._pasteBtn, hasClip, self._T.MutedGold)
    end

    function GraphEditor:_clearSelection()
        self._state.selection = { indices = {}, primary = nil }
    end

    function GraphEditor:_selectSingle(idx)
        self._state.selection = { indices = { [idx] = true }, primary = idx }
    end

    function GraphEditor:_toggleSelectIndex(idx)
        local sel = self._state.selection
        if sel.indices[idx] then
            sel.indices[idx] = nil
            if sel.primary == idx then
                sel.primary = next(sel.indices)
            end
        else
            sel.indices[idx] = true
            sel.primary = idx
        end
    end

    function GraphEditor:_isSelected(idx)
        return self._state.selection.indices[idx] == true
    end

    function GraphEditor:_selectedCount()
        local c = 0
        for _ in pairs(self._state.selection.indices) do
            c = c + 1
        end
        return c
    end

    function GraphEditor:_getPrimary()
        return self._state.selection.primary
    end

    function GraphEditor:_kpToNorm(kp)
        return U.dataToNorm(self._view, kp.time, kp.value, self._state.rangeMin, self._state.rangeMax)
    end

    function GraphEditor:_daPos()
        return self._drawArea.AbsolutePosition
    end
    function GraphEditor:_daSz()
        return self._drawArea.AbsoluteSize
    end

    function GraphEditor:_mouseNorm()
        local m = UserInputService:GetMouseLocation()
        local p = self:_daPos()
        local s = self:_daSz()
        return (m.X - p.X) / s.X, (m.Y - p.Y) / s.Y
    end

    function GraphEditor:_mouseInGraph()
        local nx, ny = self:_mouseNorm()
        return nx >= -0.05 and nx <= 1.05 and ny >= -0.05 and ny <= 1.05
    end

    -- No ghost, box select or wheel zoom under an overlay (edit popover, Simplify, help,
    -- Show popup) or an edge bar (status bar, preset strip).
    function GraphEditor:_isMouseOverUI()
        local mouse = UserInputService:GetMouseLocation()
        local function isOver(frame)
            if not frame or not frame.Visible then
                return false
            end
            local pos = frame.AbsolutePosition
            local sz = frame.AbsoluteSize
            return mouse.X >= pos.X and mouse.X <= pos.X + sz.X and mouse.Y >= pos.Y and mouse.Y <= pos.Y + sz.Y
        end
        -- The plot hidden behind another page of the window, or covered at the cursor by
        -- a menu, a popup, an open list or another panel (Widgets.pointerBlocked): no
        -- plot input.
        if not self._graphFrame.Visible then
            return true
        end
        if Widgets.pointerBlocked(self._graphFrame) then
            return true
        end
        if isOver(self._editPanel) then
            return true
        end
        if isOver(self._simpPanel) then
            return true
        end
        if isOver(self._helpOverlay) then
            return true
        end
        if isOver(self._statusBar) then
            return true
        end
        if isOver(self._presetStrip) then
            return true
        end
        if isOver(self._showPopup) then
            return true
        end
        if self:_isTextBoxFocused() then
            return true
        end
        return false
    end

    -- Product of every UIScale up the ancestry (nested UIScales multiply), floored at
    -- 0.01 for callers that divide by it.
    function GraphEditor:_getUIScale()
        return self:_scaleFrom(self._panel)
    end

    -- Scale of the panel's ancestors only (position math: Position.Offset lives in the
    -- parent's space).
    function GraphEditor:_getOuterUIScale()
        return self:_scaleFrom(self._panel and self._panel.Parent)
    end

    function GraphEditor:_scaleFrom(f)
        local scale = 1
        while f and f:IsA("GuiBase2d") do
            local usc = f:FindFirstChildOfClass("UIScale")
            if usc then
                scale = scale * usc.Scale
            end
            f = f.Parent
        end
        return math.max(0.01, scale)
    end

    function GraphEditor:_normToData(nx, ny)
        return U.normToData(self._view, nx, ny, self._state.rangeMin, self._state.rangeMax)
    end

    function GraphEditor:_findNearest()
        local s = self._state
        local kps = s.keypoints
        local sz = self:_daSz()
        local mnx, mny = self:_mouseNorm()

        local function pxDist(vnx, vny)
            local dx = (mnx - vnx) * sz.X
            local dy = (mny - vny) * sz.Y
            return math.sqrt(dx * dx + dy * dy)
        end

        local bi, bd = nil, C.HIT_LIMIT_PX
        for i, kp in ipairs(kps) do
            local knx, kny = self:_kpToNorm(kp)
            local d = pxDist(knx, kny)
            if d < bd then
                bd = d
                bi = i
            end
        end

        -- Envelope ticks and bezier handles (primary keypoint only) compete on cursor
        -- distance, each within its own hit radius (ENV_HIT_PX, HANDLE_HIT_PX).
        local bestType, bestDist = nil, math.huge

        if s.envelopeEnabled and s.selection.primary then
            local pri = s.selection.primary
            local kp = kps[pri]
            if kp then
                local knx, kny = self:_kpToNorm(kp)
                local tNy, bNy
                if kp.envelope > 0 then
                    _, tNy = U.dataToNorm(self._view, kp.time, kp.value + kp.envelope, s.rangeMin, s.rangeMax)
                    _, bNy = U.dataToNorm(self._view, kp.time, kp.value - kp.envelope, s.rangeMin, s.rangeMax)
                else
                    tNy = kny - C.ENV_ZERO_OFFSET
                    bNy = kny + C.ENV_ZERO_OFFSET
                end
                local dTop = pxDist(knx, tNy)
                local dBot = pxDist(knx, bNy)
                if dTop < C.ENV_HIT_PX and dTop < bestDist then
                    bestType, bestDist = "envTop", dTop
                end
                if dBot < C.ENV_HIT_PX and dBot < bestDist then
                    bestType, bestDist = "envBot", dBot
                end
            end
        end

        if s.handlesEnabled and s.selection.primary then
            local pri = s.selection.primary
            local kp = kps[pri]
            if kp then
                if pri < #kps then
                    local hnx, hny = U.dataToNorm(
                        self._view,
                        kp.time + kp.handleOutX,
                        kp.value + kp.handleOutY,
                        s.rangeMin,
                        s.rangeMax
                    )
                    local d = pxDist(hnx, hny)
                    if d < C.HANDLE_HIT_PX and d < bestDist then
                        bestType, bestDist = "handleOut", d
                    end
                end
                if pri > 1 then
                    local hnx, hny = U.dataToNorm(
                        self._view,
                        kp.time + kp.handleInX,
                        kp.value + kp.handleInY,
                        s.rangeMin,
                        s.rangeMax
                    )
                    local d = pxDist(hnx, hny)
                    if d < C.HANDLE_HIT_PX and d < bestDist then
                        bestType, bestDist = "handleIn", d
                    end
                end
            end
        end

        -- An overlay beats the keypoint only when strictly closer, so a click on its
        -- centre stays "kp".
        if bestType and bestDist < (bd or C.HIT_LIMIT_PX) then
            return bestType, s.selection.primary
        end

        if bi then
            return "kp", bi
        end

        return nil, nil
    end

    function GraphEditor:_isTextBoxFocused()
        local boxes = {
            self._tIn,
            self._vIn,
            self._eIn,
            self._rMinIn,
            self._rMaxIn,
            self._segIn,
            self._envAddIn,
            self._codeBox
        }
        for _, tb in ipairs(boxes) do
            if tb and tb:IsFocused() then
                return true
            end
        end
        return false
    end

    function GraphEditor:_autoExpandRange(value, envelope)
        local s = self._state
        local top = value + (envelope or 0)
        local bot = value - (envelope or 0)
        local changed = false
        local currentRange = math.max(0.001, s.rangeMax - s.rangeMin)
        local pad = math.max(0.5, currentRange * 0.3)

        if top > s.rangeMax then
            s.rangeMax = top + pad
            changed = true
        end
        if bot < s.rangeMin then
            s.rangeMin = bot - pad
            changed = true
        end

        if changed then
            self._rMinIn.Text = string.format("%.3g", s.rangeMin :: number)
            self._rMaxIn.Text = string.format("%.3g", s.rangeMax :: number)
        end
    end

    function GraphEditor:_adaptRange(forceUnit)
        local s = self._state
        if #s.keypoints == 0 then
            return
        end
        -- Fit includes handle ends in bezier mode. forceUnit (default true) keeps 0..1 in
        -- view; the Fit button passes false for a tight crop.
        local fu = forceUnit
        if fu == nil then
            fu = true
        end
        local newMin, newMax = U.autoRange(s.keypoints, s.handlesEnabled, fu)
        if newMin ~= s.rangeMin or newMax ~= s.rangeMax then
            s.rangeMin = newMin
            s.rangeMax = newMax
            self._rMinIn.Text = string.format("%.3g", s.rangeMin :: number)
            self._rMaxIn.Text = string.format("%.3g", s.rangeMax :: number)
            self:_redraw()
        end
    end

    -- onPreview at most once per C.PREVIEW_INTERVAL: a call inside the window arms one
    -- deferred preview, which checks the editor is still open.
    function GraphEditor:_tryPreview()
        if not self._state.onPreview then
            return
        end
        local now = os.clock()
        if now - self._lastPreviewTime < C.PREVIEW_INTERVAL then
            if not self._previewPending then
                self._previewPending = true
                task.delay(C.PREVIEW_INTERVAL, function()
                    self._previewPending = false
                    if self._panel.Visible and self._state.onPreview then
                        self._lastPreviewTime = os.clock()
                        self._state.onPreview(self:_toSeq())
                    end
                end)
            end
            return
        end
        self._lastPreviewTime = now
        self._state.onPreview(self:_toSeq())
    end

    function GraphEditor:_toSeq()
        self:_laySmooth()
        local s = self._state
        local kps = s.keypoints
        if not s.handlesEnabled then
            local nk = {}
            for _, kp in ipairs(kps) do
                local env = s.envelopeEnabled and kp.envelope or 0
                table.insert(nk, NumberSequenceKeypoint.new(kp.time, kp.value, env))
            end
            return NumberSequence.new(nk)
        end
        -- Bezier bake: dense samples reduced by RDP to the segment budget, so points land
        -- where the curve bends; epsilon is bisected for the densest result within
        -- budget.
        local envOn = s.envelopeEnabled
        local budget = math.clamp(s.segments + 1, 3, C.MAX_KEYPOINTS)
        local samples = self:_sampleCurve(96)
        local valRange = math.max(1e-9, (s.rangeMax or 1) - (s.rangeMin or 0))
        local lo, hi = 0, valRange
        local best = nil
        for _ = 1, 25 do
            local mid = (lo + hi) / 2
            local keep = self:_rdpSimplify(samples, mid)
            if #keep <= budget then
                if not best or #keep > #best then
                    best = keep
                end
                hi = mid
            else
                lo = mid
            end
        end
        if not best then
            best = self:_rdpSimplify(samples, valRange)
        end

        -- The envelope interpolates the authored keypoints linearly, as in linear mode.
        local function envAt(t)
            local env = kps[#kps].envelope
            for i = 1, #kps - 1 do
                if t >= kps[i].time and (t <= kps[i + 1].time or i == #kps - 1) then
                    local sr = kps[i + 1].time - kps[i].time
                    local u = U.clamp(sr > 0 and ((t - kps[i].time) / sr) or 0, 0, 1)
                    env = kps[i].envelope + (kps[i + 1].envelope - kps[i].envelope) * u
                    break
                end
            end
            return env
        end

        -- NumberSequence rejects non-ascending times, and curve samples can tie at
        -- overhangs.
        local nk = {}
        local lastT = -1
        for _, idx in ipairs(best) do
            local sm = samples[idx]
            local t = U.clamp(sm.time, 0, 1)
            if t > lastT + 1e-4 then
                table.insert(nk, NumberSequenceKeypoint.new(t, sm.value, envOn and envAt(t) or 0))
                lastT = t
            end
        end
        if #nk < 2 then
            local v = #nk == 1 and nk[1].Value or (samples[1] and samples[1].value or 0)
            local e = #nk == 1 and nk[1].Envelope or 0
            nk = { NumberSequenceKeypoint.new(0, v, e), NumberSequenceKeypoint.new(1, v, e) }
        end
        -- Exact endpoint times; endpoint envelopes kept.
        nk[1] = NumberSequenceKeypoint.new(0, nk[1].Value, nk[1].Envelope)
        nk[#nk] = NumberSequenceKeypoint.new(1, nk[#nk].Value, nk[#nk].Envelope)
        return NumberSequence.new(nk)
    end

    -- Serializable bezier keypoint data, or nil with handles off.
    function GraphEditor:_getBezierData()
        if not self._state.handlesEnabled then
            return nil
        end
        -- Envelope off writes zero envelopes: reopening prefers the bezier data and would
        -- bring the old ones back.
        local envOn = self._state.envelopeEnabled == true
        local data = {}
        for _, kp in ipairs(self._state.keypoints) do
            table.insert(data, {
                t = kp.time,
                v = kp.value,
                e = envOn and kp.envelope or 0,
                hix = kp.handleInX,
                hiy = kp.handleInY,
                hox = kp.handleOutX,
                hoy = kp.handleOutY
            })
        end
        -- The Smooth slider's amount rides on the first entry (Smooth.amountOf reads it
        -- back): the readers of this data take only the fields they know.
        if (self._state.smooth or 0) > 0 and data[1] then
            data[1].sm = self._state.smooth
        end
        return data
    end

    -- Flips values about their midpoint. Not a time reverse, which is
    -- ColorGradientEditor's Invert: a NumberSequence wants the value flip, a gradient the
    -- time flip.
    function GraphEditor:_invertGraph()
        local s = self._state
        local kps = s.keypoints
        if not kps or #kps < 2 then
            return
        end
        self:_pushUndo()
        -- Hinges on the data's extents, not the view, so zoom does not change the result.
        local vMin, vMax = math.huge, -math.huge
        for _, kp in ipairs(kps) do
            vMin = math.min(vMin, kp.value)
            vMax = math.max(vMax, kp.value)
        end
        -- Handle Y negates with the values; handle X stays (time is not reversed).
        for _, kp in ipairs(kps) do
            kp.value = vMin + (vMax - kp.value)
            kp.handleInY = -kp.handleInY
            kp.handleOutY = -kp.handleOutY
        end
        self:_clearSelection()
        self:_redraw()
        self:_tryPreview()
        self:_showActionPopup("Inverted")
    end
end
