--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Rendering mixin: theme refresh, keypoint state, undo / redo, the handle and Smooth toggles, presets,
    and loading a sequence (with bezier detection). Layout belongs to the view (ViewClassic,
    ViewCompact); drawing is RenderDraw, simplification RenderSimplify.
]]

local U = require(script.Parent.Util)

local C = require(script.Parent.Constants)

local Smooth = require(script.Parent.Smooth)

return function(GraphEditor)
    function GraphEditor:RefreshTheme()
        local T = self._T
        for _, p in ipairs(self._themeRefs.panels) do
            if p.Parent then
                p.BackgroundColor3 = T.PanelBg
                p.BackgroundTransparency = T.PanelAlpha
            end
        end
        for _, b in ipairs(self._themeRefs.blobs) do
            if b.Parent then
                b.BackgroundColor3 = T.BlobBg
                if not b:GetAttribute("_opaqueBlob") then
                    b.BackgroundTransparency = T.BlobAlpha
                end
            end
        end
        for _, s in ipairs(self._themeRefs.strokes) do
            if s.Parent then
                s.Color = T.Border
                s.Transparency = T.BorderAlpha
            end
        end
        for _, sb in ipairs(self._themeRefs.scrollbars) do
            if sb.Parent then
                sb.ScrollBarImageColor3 = T.ScrollBar
            end
        end
        -- Controls coloured per property, {instance, property, themeColorKey}
        -- (BuildUI.trackColor).
        for _, e in ipairs(self._themeRefs.colored or {}) do
            local inst, prop, key = e[1], e[2], e[3]
            if inst and inst.Parent and T[key] then
                inst[prop] = T[key]
            end
        end
        -- The edit panel stays opaque: colour only.
        if self._editPanel then
            self._editPanel.BackgroundColor3 = T.BlobBg
        end
        if self._editCaret then
            self._editCaret.BackgroundColor3 = T.BlobBg
        end
        -- Plot background and preset thumbs: a darker shade of PanelBg unless the theme
        -- names one.
        local graphBg = T.GraphBg
            or (self._plotSunken and T.Sunken)
            or Color3.fromRGB(T.PanelBg.R * 255 * 0.4, T.PanelBg.G * 255 * 0.4, T.PanelBg.B * 255 * 0.4)
        if self._plotSurface then
            self._plotSurface.BackgroundColor3 = graphBg
        end
        if self._presetThumbs then
            for _, thumb in ipairs(self._presetThumbs) do
                if thumb.Parent then
                    thumb.BackgroundColor3 = graphBg
                end
            end
        end
        self:_updateUndoRedoBtns()
        self:_updatePasteBtn()
        if self._panel.Visible then
            task.defer(function()
                self:_redraw()
            end)
        end
    end
    function GraphEditor:_layoutEditPanel()
        local showEnv = self._state.envelopeEnabled
        self._eRow.Visible = showEnv
        local CARET_H = 8
        local inputRows = showEnv and 3 or 2
        local delY = CARET_H + inputRows * C.EDITPANEL_ROW_H + inputRows * C.EDITPANEL_GAP
        self._editDelBtn.Position = UDim2.new(0, C.EDITPANEL_PAD, 0, delY)
        local h = delY + C.EDITPANEL_ROW_H + C.EDITPANEL_PAD
        self._editPanel.Size = UDim2.new(0, C.EDITPANEL_W, 0, h)
        self._editPanelFullH = h
        local pri = self:_getPrimary()
        local kps = self._state.keypoints
        local canDelete = pri and pri > 1 and pri < #kps
        self._editDelBtn.TextColor3 = canDelete and self._T.MutedGold or self._T.DarkGold
        self._editDelBtn.AutoButtonColor = canDelete or false
    end
    -- In linear mode only the new keypoint gets handles (_initLinearHandlesAt): handles
    -- authored in bezier mode on the others are kept while handles are off.
    function GraphEditor:_addKp(time, value)
        local s = self._state
        if #s.keypoints >= C.MAX_KEYPOINTS then
            self:_showActionPopup("Roblox limit: " .. C.MAX_KEYPOINTS .. " keypoints")
            return
        end
        self:_pushUndo()
        local kp = {
            time = time,
            value = value,
            envelope = 0,
            handleInX = -0.05,
            handleInY = 0,
            handleOutX = 0.05,
            handleOutY = 0
        }
        local idx = #s.keypoints + 1
        for i, e in ipairs(s.keypoints) do
            if time < e.time then
                idx = i
                break
            end
        end
        table.insert(s.keypoints, idx, kp)
        if s.handlesEnabled then
            self:_initH(idx)
        else
            self:_initLinearHandlesAt(idx)
        end
        local insertedIdx
        for i, k in ipairs(s.keypoints) do
            if k == kp then
                insertedIdx = i
                break
            end
        end
        if insertedIdx then
            self:_selectSingle(insertedIdx)
        end
        if self._editPanelOpen then
            self:_updateEditPanelValues()
            self:_positionEditPanel()
        end
        self:_redraw()
        self:_tryPreview()
        self:_showActionPopup("Added keypoint")
    end
    function GraphEditor:_delSelected()
        local s = self._state
        if #s.keypoints <= 2 then
            return
        end
        self:_pushUndo()
        local toDelete = {}
        for idx in pairs(s.selection.indices) do
            if idx > 1 and idx < #s.keypoints then
                table.insert(toDelete, idx)
            end
        end
        if #toDelete == 0 then
            return
        end
        local count = #toDelete
        table.sort(toDelete, function(a, b)
            return a > b
        end)
        for _, idx in ipairs(toDelete) do
            table.remove(s.keypoints, idx)
        end
        self:_clearSelection()
        self:_hideEditPanel()
        self:_redraw()
        self:_tryPreview()
        self:_showActionPopup("Deleted " .. count .. " keypoint(s)")
    end
    -- Handles a third of each neighbouring segment long, along the line through the
    -- neighbours; at least MIN_HANDLE_FRAC so they can be grabbed, but never past the
    -- neighbour's time.
    function GraphEditor:_initH(idx)
        local s = self._state
        local kp = s.keypoints[idx]
        if not kp then
            return
        end
        local prev, nxt = s.keypoints[idx - 1], s.keypoints[idx + 1]
        local prevGap = prev and (kp.time - prev.time) or 0
        local nxtGap = nxt and (nxt.time - kp.time) or 0
        local dtI = math.min(math.max(prevGap / 3, C.MIN_HANDLE_FRAC), prevGap)
        local dtO = math.min(math.max(nxtGap / 3, C.MIN_HANDLE_FRAC), nxtGap)
        local tan = 0
        if prev and nxt then
            local d = nxt.time - prev.time
            if d > 0 then
                tan = (nxt.value - prev.value) / d
            end
        end
        kp.handleInX = -dtI
        kp.handleInY = -tan * dtI
        kp.handleOutX = dtO
        kp.handleOutY = tan * dtO
    end
    -- Seeds handles along each segment's own slope so the bezier matches the linear
    -- curve; same length floor as _initH, the slope kept by scaling Y.
    function GraphEditor:_initLinearHandles()
        local kps = self._state.keypoints
        for i = 1, #kps do
            self:_initLinearHandlesAt(i)
        end
    end
    -- _initLinearHandles for one keypoint (_addKp), leaving the others' handles as they
    -- are.
    function GraphEditor:_initLinearHandlesAt(idx)
        local kps = self._state.keypoints
        local kp = kps[idx]
        if not kp then
            return
        end
        local prev, nxt = kps[idx - 1], kps[idx + 1]
        if prev then
            local gap = kp.time - prev.time
            local slope = (gap > 0) and ((kp.value - prev.value) / gap) or 0
            local dtI = math.min(math.max(gap / 3, C.MIN_HANDLE_FRAC), gap)
            kp.handleInX = -dtI
            kp.handleInY = -slope * dtI
        else
            kp.handleInX = 0
            kp.handleInY = 0
        end
        if nxt then
            local gap = nxt.time - kp.time
            local slope = (gap > 0) and ((nxt.value - kp.value) / gap) or 0
            local dtO = math.min(math.max(gap / 3, C.MIN_HANDLE_FRAC), gap)
            kp.handleOutX = dtO
            kp.handleOutY = slope * dtO
        else
            kp.handleOutX = 0
            kp.handleOutY = 0
        end
    end
    function GraphEditor:_snapshotKps()
        local snap = {}
        for _, kp in ipairs(self._state.keypoints) do
            table.insert(snap, {
                time = kp.time,
                value = kp.value,
                envelope = kp.envelope,
                handleInX = kp.handleInX,
                handleInY = kp.handleInY,
                handleOutX = kp.handleOutX,
                handleOutY = kp.handleOutY
            })
        end
        return snap
    end
    -- A snapshot holds the keypoints, the selection and the handle and envelope toggles;
    -- segments and range are recomputed on restore. handlesEnabled is in it because
    -- _applyPreset changes it in the same undo step.
    function GraphEditor:_pushUndo()
        local snapKps = self:_snapshotKps()
        local primary = self._state.selection.primary
        local handlesEnabled = self._state.handlesEnabled
        local envelopeEnabled = self._state.envelopeEnabled
        local smooth = self._state.smooth
        -- A snapshot equal to the last is dropped: _onDown pushes on mouse down, before
        -- anything changed.
        local last = self._undoStack[#self._undoStack]
        if
            last
            and last.selection.primary == primary
            and last.handlesEnabled == handlesEnabled
            and last.envelopeEnabled == envelopeEnabled
            and last.smooth == smooth
            and #last.keypoints == #snapKps
        then
            local same = true
            for i = 1, #snapKps do
                local a, b = last.keypoints[i], snapKps[i]
                if
                    a.time ~= b.time
                    or a.value ~= b.value
                    or a.envelope ~= b.envelope
                    or a.handleInX ~= b.handleInX
                    or a.handleInY ~= b.handleInY
                    or a.handleOutX ~= b.handleOutX
                    or a.handleOutY ~= b.handleOutY
                then
                    same = false
                    break
                end
            end
            -- Selection-only changes are kept, so Ctrl+Z restores the selection too.
            if same then
                local lastIndices = last.selection.indices or {}
                local nowIndices = self._state.selection.indices or {}
                local lastCount, nowCount = 0, 0
                for _ in pairs(lastIndices) do
                    lastCount = lastCount + 1
                end
                for _ in pairs(nowIndices) do
                    nowCount = nowCount + 1
                end
                if lastCount ~= nowCount then
                    same = false
                else
                    for k in pairs(lastIndices) do
                        if not nowIndices[k] then
                            same = false
                            break
                        end
                    end
                end
            end
            if same then
                return
            end
        end
        -- Copied: the selection set is changed in place.
        local indicesCopy = {}
        if self._state and self._state.selection and self._state.selection.indices then
            for k, v in pairs(self._state.selection.indices) do
                indicesCopy[k] = v
            end
        end
        table.insert(self._undoStack, {
            keypoints = snapKps,
            selection = { primary = primary, indices = indicesCopy },
            handlesEnabled = handlesEnabled,
            envelopeEnabled = envelopeEnabled,
            smooth = smooth
        })
        self._redoStack = {}
        if #self._undoStack > C.UNDO_LIMIT then
            table.remove(self._undoStack, 1)
        end
        self:_updateUndoRedoBtns()
    end
    -- Selection (primary and the multi-select set) for undo and redo.
    local function _snapSelection(state)
        local indicesCopy = {}
        if state and state.selection and state.selection.indices then
            for k, v in pairs(state.selection.indices) do
                indicesCopy[k] = v
            end
        end
        return { primary = state.selection.primary, indices = indicesCopy }
    end
    local function _restoreSelection(self, snapshot)
        if not snapshot.selection then
            self:_clearSelection()
            return
        end
        self._state.selection.primary = snapshot.selection.primary
        self._state.selection.indices = {}
        if snapshot.selection.indices then
            for k, v in pairs(snapshot.selection.indices) do
                self._state.selection.indices[k] = v
            end
        end
    end

    -- The entry undo and redo push for the state as it stands now.
    local function _entryNow(self)
        return {
            keypoints = self:_snapshotKps(),
            selection = _snapSelection(self._state),
            handlesEnabled = self._state.handlesEnabled,
            envelopeEnabled = self._state.envelopeEnabled,
            smooth = self._state.smooth
        }
    end

    -- Takes an entry off one stack, after keeping the state as it stands on the other.
    local function _stepHistory(self, from, to)
        if #from == 0 then
            return
        end
        table.insert(to, _entryNow(self))
        local snapshot = table.remove(from)
        self._state.keypoints = snapshot.keypoints
        if snapshot.handlesEnabled ~= nil then
            self._state.handlesEnabled = snapshot.handlesEnabled
        end
        if snapshot.envelopeEnabled ~= nil then
            self._state.envelopeEnabled = snapshot.envelopeEnabled
        end
        self._state.smooth = snapshot.smooth or 0
        self:_showSmooth(self._state.smooth)
        _restoreSelection(self, snapshot)
        self:_hideEditPanel()
        self:_adaptRange()
        self:_syncUIToState()
        self:_redraw()
        self:_tryPreview()
        self:_updateUndoRedoBtns()
    end

    function GraphEditor:_undo()
        _stepHistory(self, self._undoStack, self._redoStack)
    end
    function GraphEditor:_redo()
        _stepHistory(self, self._redoStack, self._undoStack)
    end
    -- Header buttons with nothing to act on are drawn in the theme's muted text, faded,
    -- so they follow the theme like every other button. Also run by RefreshTheme.
    local DISABLED_TEXT_TRANSPARENCY = 0.55
    function GraphEditor:_paintHeaderButton(button, enabled, enabledColor)
        button.TextColor3 = enabled and enabledColor or self._T.MutedGold
        button.TextTransparency = enabled and 0 or DISABLED_TEXT_TRANSPARENCY
    end
    function GraphEditor:_updateUndoRedoBtns()
        self:_paintHeaderButton(self._undoBtn, #self._undoStack > 0, self._T.Gold)
        self:_paintHeaderButton(self._redoBtn, #self._redoStack > 0, self._T.Gold)
    end
    -- Keeps a keypoint's handle X within its neighbours' times (0 and 1 at the ends) so
    -- the bezier stays a function of time, and re-clamps the neighbours' facing handles.
    function GraphEditor:_reclampHandles(idx)
        local kps = self._state.keypoints
        local n = #kps
        if not kps[idx] then
            return
        end
        local kp = kps[idx]
        local prev = kps[idx - 1]
        local nxt = kps[idx + 1]
        local minInX = prev and (prev.time - kp.time) or -kp.time
        local maxOutX = nxt and (nxt.time - kp.time) or (1 - kp.time)
        if kp.handleInX then
            kp.handleInX = U.round(math.clamp(kp.handleInX, minInX, 0), 4)
        end
        if kp.handleOutX then
            kp.handleOutX = U.round(math.clamp(kp.handleOutX, 0, maxOutX), 4)
        end
        if prev and prev.handleOutX then
            prev.handleOutX = U.round(math.clamp(prev.handleOutX, 0, kp.time - prev.time), 4)
        end
        if nxt and nxt.handleInX then
            nxt.handleInX = U.round(math.clamp(nxt.handleInX, kp.time - nxt.time, 0), 4)
        end
    end

    -- _reclampHandles on every keypoint: on load, and after edits that move many.
    function GraphEditor:_reclampAllHandles()
        for i = 1, #self._state.keypoints do
            self:_reclampHandles(i)
        end
    end

    function GraphEditor:_toggleHandles()
        local s = self._state
        self:_pushUndo()
        s.handlesEnabled = not s.handlesEnabled
        if not s.handlesEnabled then
            s.smooth = 0
            self._smoothTurnedHandlesOn = false
            self:_showSmooth(0)
        end
        if s.handlesEnabled and not self._handlesEverEnabled then
            self:_initLinearHandles()
            self._handlesEverEnabled = true
        end
        -- Handles off keeps their data so turning them on restores the curve; drawing and
        -- baking skip them.
        self:_syncUIToState()
        self:_redraw()
        self:_tryPreview()
    end
    -- The Smooth slider (ViewCompact/BottomRow). Above 0 the handles are laid from the
    -- keypoints at every redraw and bake (_laySmooth), so the curve eases through each
    -- keypoint and keeps easing as they move; dragging a handle by hand gives the handles
    -- back (InputWiring). At 0 they lie along the straight segments again, and go off if
    -- Smooth turned them on. One undo step a drag.
    function GraphEditor:_setSmooth(amount)
        local s = self._state
        if not self._smoothDragging then
            self:_pushUndo()
            self._smoothDragging = true
        end
        s.smooth = math.clamp(amount, 0, 1)
        if s.smooth > 0 and not s.handlesEnabled then
            s.handlesEnabled = true
            self._handlesEverEnabled = true
            self._smoothTurnedHandlesOn = true
        elseif s.smooth == 0 then
            Smooth.lay(s.keypoints, 0)
            if self._smoothTurnedHandlesOn then
                s.handlesEnabled = false
                self._smoothTurnedHandlesOn = false
            end
        end
        self:_syncUIToState()
        self:_redraw()
        self:_tryPreview()
    end

    function GraphEditor:_endSmoothDrag()
        self._smoothDragging = false
    end

    -- While Smooth is above 0, the handles follow the keypoints.
    function GraphEditor:_laySmooth()
        local s = self._state
        if s.smooth > 0 and s.handlesEnabled then
            Smooth.lay(s.keypoints, s.smooth)
        end
    end

    -- Hands the handles back to the user: their next drag is theirs to keep.
    function GraphEditor:_releaseSmooth()
        if self._state.smooth > 0 then
            self._state.smooth = 0
            self._smoothTurnedHandlesOn = false
            self:_showSmooth(0)
        end
    end

    -- Shows the amount on the view's slider; a view without one (Classic) shows nothing.
    function GraphEditor:_showSmooth(_amount) end

    function GraphEditor:_toggleEnvelope()
        self:_pushUndo()
        local s = self._state
        s.envelopeEnabled = not s.envelopeEnabled
        self:_syncUIToState()
        if self._editPanelOpen then
            self:_layoutEditPanel()
        end
        self:_redraw()
        self:_tryPreview()
    end
    function GraphEditor:_toggleSync()
        self._state.syncHandles = not self._state.syncHandles
        self._syncBtn.TextColor3 = self._state.syncHandles and self._T.Green or self._T.DarkGold
    end
    function GraphEditor:_toggleHelp()
        if self._helpVisible then
            self:_hideHelp()
        else
            self._helpVisible = true
            self._helpOverlay.Visible = true
            self._helpBtn.TextColor3 = self._T.Green
        end
    end
    function GraphEditor:_hideHelp()
        self._helpVisible = false
        self._helpOverlay.Visible = false
        self._helpBtn.TextColor3 = self._T.DarkGold
    end
    -- Presets are authored normalized (0..1); map them into the user's current range so
    -- applying one never moves the view. value = rangeMin + v*span; handle Y offsets
    -- scale by span only.
    function GraphEditor:_applyPreset(presetIndex)
        local preset = C.PRESETS[presetIndex]
        if not preset then
            return
        end
        self:_pushUndo()
        local s = self._state
        local rMin, rMax = s.rangeMin, s.rangeMax
        if rMax <= rMin then
            rMin, rMax = 0, 1
        end
        local span = rMax - rMin
        s.keypoints = {}
        for _, kp in ipairs(preset.kps) do
            table.insert(s.keypoints, {
                time = kp[1],
                value = rMin + kp[2] * span,
                envelope = 0,
                handleInX = kp.hInX or -0.05,
                handleInY = (kp.hInY or 0) * span,
                handleOutX = kp.hOutX or 0.05,
                handleOutY = (kp.hOutY or 0) * span
            })
        end
        s.handlesEnabled = preset.handles
        self._handlesEverEnabled = preset.handles
        s.smooth = 0
        self._smoothTurnedHandlesOn = false
        self:_showSmooth(0)
        if not preset.handles then
            self:_initLinearHandles()
        end
        self:_reclampAllHandles() -- a preset's handles may pass a neighbour
        self:_syncUIToState()
        self:_clearSelection()
        self:_hideEditPanel()
        self:_layoutEditPanel()
        self:_redraw()
        self:_tryPreview()
        self:_showActionPopup("Applied: " .. preset.name)
    end
    function GraphEditor:_load(seq, bezierJSON)
        U.poolReleaseAll(self._linePool)
        U.poolReleaseAll(self._dotPool)
        U.poolReleaseAll(self._stripPool)
        U.poolReleaseAll(self._labelPool)
        self._undoStack = {}
        self._redoStack = {}
        local s = self._state
        s.keypoints = {}
        -- Stored handle data first: it round-trips exactly.
        local loadedBezier = false
        s.smooth = 0
        self._smoothTurnedHandlesOn = false
        self._smoothDragging = false
        if bezierJSON and bezierJSON ~= "" then
            local ok, data = pcall(function()
                return game:GetService("HttpService"):JSONDecode(bezierJSON)
            end)
            if ok and typeof(data) == "table" and #data >= 2 then
                s.smooth = Smooth.amountOf(data)
                for _, kp in ipairs(data) do
                    table.insert(s.keypoints, {
                        time = kp.t,
                        value = kp.v,
                        envelope = kp.e or 0,
                        handleInX = kp.hix or -0.05,
                        handleInY = kp.hiy or 0,
                        handleOutX = kp.hox or 0.05,
                        handleOutY = kp.hoy or 0
                    })
                end
                loadedBezier = true
            end
        end
        -- Handles saved beside the graph are fitted to it: a writer that scaled or
        -- shifted the graph alone (any tool, any version) gets them moved onto it; ones
        -- that draw another curve would open a curve the item does not play, and Apply
        -- would write it over the graph: the graph wins.
        if loadedBezier and seq then
            local seqKps = {}
            for _, kp in ipairs(seq.Keypoints) do
                table.insert(seqKps, { time = kp.Time, value = kp.Value })
            end
            local fitted = U.fitHandles(seqKps, s.keypoints)
            if fitted then
                s.keypoints = fitted
            else
                s.keypoints = {}
                s.smooth = 0
                loadedBezier = false
            end
        end
        if not loadedBezier then
            if not seq then
                s.keypoints = {
                    {
                        time = 0,
                        value = 0,
                        envelope = 0,
                        handleInX = -0.05,
                        handleInY = 0,
                        handleOutX = 0.05,
                        handleOutY = 0
                    },
                    {
                        time = 1,
                        value = 0,
                        envelope = 0,
                        handleInX = -0.05,
                        handleInY = 0,
                        handleOutX = 0.05,
                        handleOutY = 0
                    }
                }
            else
                for _, kp in ipairs(seq.Keypoints) do
                    table.insert(s.keypoints, {
                        time = kp.Time,
                        value = kp.Value,
                        envelope = kp.Envelope,
                        handleInX = -0.05,
                        handleInY = 0,
                        handleOutX = 0.05,
                        handleOutY = 0
                    })
                end
            end
        end
        local detectedBezier = loadedBezier
        if not detectedBezier and self:_isBezierBaked(s.keypoints) then
            local bezKps = self:_reconstructBezier(s.keypoints)
            if bezKps then
                s.keypoints = bezKps
                detectedBezier = true
            end
        end
        -- Open auto-detect: include [0,1] for normalized properties (Transparency, etc.).
        s.rangeMin, s.rangeMax = U.autoRange(s.keypoints, detectedBezier, true)
        self._rMinIn.Text = string.format("%.3g", s.rangeMin)
        self._rMaxIn.Text = string.format("%.3g", s.rangeMax)
        if detectedBezier then
            s.handlesEnabled = true
            self._handlesEverEnabled = true
        else
            for i = 1, #s.keypoints do
                self:_initH(i)
            end
            s.handlesEnabled = false
            self._handlesEverEnabled = false
        end
        local hasEnv = false
        for _, kp in ipairs(s.keypoints) do
            if kp.envelope > 0.001 then
                hasEnv = true
                break
            end
        end
        s.envelopeEnabled = hasEnv
        -- Stored handles may pass their neighbours: re-clamped on open.
        self:_reclampAllHandles()
        self:_showSmooth(s.smooth)
        self:_syncUIToState()
        self:_clearSelection()
        self:_hideEditPanel()
        self:_layoutEditPanel()
        self:_updateUndoRedoBtns()
        -- A no-op (Util.viewFitAll).
        U.viewFitAll(self._view)
    end
    -- A baked bezier opens as 8 or more evenly spaced keypoints with no envelope; such a
    -- graph is refitted to bezier handles, and _verifyBezierFit rejects a fit outside its
    -- tolerance (it then loads as linear).
    function GraphEditor:_isBezierBaked(kps)
        local n = #kps
        if n < 8 then
            return false
        end
        local step = 1 / (n - 1)
        for i, kp in ipairs(kps) do
            if math.abs(kp.time - (i - 1) * step) > 0.005 then
                return false
            end
            if kp.envelope > 0.001 then
                return false
            end
        end
        return true
    end
    function GraphEditor:_reconstructBezier(kps)
        local n = #kps
        if n < 3 then
            return nil
        end
        local slopes = {}
        for i = 1, n do
            if i == 1 then
                slopes[i] = (kps[2].value - kps[1].value) / math.max(0.001, kps[2].time - kps[1].time)
            elseif i == n then
                slopes[i] = (kps[n].value - kps[n - 1].value) / math.max(0.001, kps[n].time - kps[n - 1].time)
            else
                slopes[i] = (kps[i + 1].value - kps[i - 1].value) / math.max(0.001, kps[i + 1].time - kps[i - 1].time)
            end
        end
        local anchorSet = { [1] = true, [n] = true }
        for i = 2, n - 1 do
            if
                (slopes[i - 1] > C.SLOPE_THRESHOLD and slopes[i + 1] < -C.SLOPE_THRESHOLD)
                or (slopes[i - 1] < -C.SLOPE_THRESHOLD and slopes[i + 1] > C.SLOPE_THRESHOLD)
            then
                anchorSet[i] = true
            end
        end
        for i = 3, n - 2 do
            if (slopes[i] - slopes[i - 1]) * (slopes[i + 1] - slopes[i]) < 0 then
                anchorSet[i] = true
            end
        end
        local anchors = {}
        for idx in pairs(anchorSet) do
            table.insert(anchors, idx)
        end
        table.sort(anchors)
        local filtered = { anchors[1] }
        for i = 2, #anchors do
            if anchors[i] - filtered[#filtered] >= 3 or anchors[i] == n then
                table.insert(filtered, anchors[i])
            end
        end
        if filtered[#filtered] ~= n then
            table.insert(filtered, n)
        end
        anchors = filtered
        if #anchors < 2 then
            return nil
        end
        local result = {}
        for j, idx in ipairs(anchors) do
            local kp = kps[idx]
            local slope = slopes[idx]
            local prevTime = kps[anchors[j - 1] or idx].time
            local nextTime = kps[anchors[j + 1] or idx].time
            local dtIn = (kp.time - prevTime) / 3
            local dtOut = (nextTime - kp.time) / 3
            table.insert(result, {
                time = kp.time,
                value = kp.value,
                envelope = 0,
                handleInX = -dtIn,
                handleInY = -slope * dtIn,
                handleOutX = dtOut,
                handleOutY = slope * dtOut
            })
        end
        if not self:_verifyBezierFit(kps, result) then
            return nil
        end
        return result
    end
    function GraphEditor:_verifyBezierFit(originalKps, bezKps)
        local vMin, vMax = math.huge, -math.huge
        for _, kp in ipairs(originalKps) do
            vMin = math.min(vMin, kp.value)
            vMax = math.max(vMax, kp.value)
        end
        local valRange = vMax - vMin
        local tolerance = math.max(0.02, valRange * 0.03)
        for _, orig in ipairs(originalKps) do
            if math.abs(orig.value - U.bezierAtTime(bezKps, orig.time)) > tolerance then
                return false
            end
        end
        return true
    end
end
