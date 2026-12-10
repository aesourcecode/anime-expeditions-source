--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    RenderDraw mixin: pooled drawing: _redraw, the grid, linear and bezier curves, envelope fills.
]]

local C = require(script.Parent.Constants)
local U = require(script.Parent.Util)
local UIConstants = require(script.Parent.Parent.UIBuilder.Constants)
local TypeScale = require(script.Parent.Parent.UIBuilder.TypeScale)

return function(GraphEditor)
    -- A grid label's face: Classic's theme font at every redraw; elsewhere the Caption
    -- role's, set the first time a label is drawn and then by TypeScale.reapply, so a
    -- redraw never undoes a live mode change. Labels are pooled for the editor's life.
    function GraphEditor:_gridLabelFont(label, theme)
        if UIConstants.MODE.Structure.Classic then
            label.Font = theme.Font
            return
        end
        self._styledLabels = self._styledLabels or {}
        if not self._styledLabels[label] then
            self._styledLabels[label] = true
            TypeScale.style(label, "Caption")
        end
    end

    -- Releases every pool and draws the current state in ZIndex order: grid, envelope,
    -- curve, keypoint dots, envelope handles, bezier handles. The hover ring's
    -- _findNearest runs only when idle.
    function GraphEditor:_redraw()
        -- Smooth's handles first, so what is drawn is what the bake and the preview
        -- write.
        self:_laySmooth()
        U.poolReleaseAll(self._linePool)
        U.poolReleaseAll(self._dotPool)
        U.poolReleaseAll(self._stripPool)
        U.poolReleaseAll(self._labelPool)

        local T = self._T
        local s = self._state
        local kps = s.keypoints
        if #kps == 0 then
            return
        end
        local ll = self._lineLayer
        local da = self._drawArea
        local absW, absH = ll.AbsoluteSize.X, ll.AbsoluteSize.Y
        if absW < 1 or absH < 1 then
            return
        end
        self._uiScale = self:_getUIScale()

        self:_drawGrid(absW, absH)

        -- The envelope draws first so the curve lies over it; with handles on, the band
        -- follows the bezier.
        if s.handlesEnabled then
            if s.envelopeEnabled then
                self:_drawEnvBez(absW, absH)
            end
            self:_drawBez(absW, absH)
        else
            if s.envelopeEnabled then
                self:_drawEnv(absW, absH)
            end
            self:_drawLin(absW, absH)
        end

        local hoveredIdx = nil
        if self._interactionState == "idle" then
            local ht, hi = self:_findNearest()
            if ht == "kp" then
                hoveredIdx = hi
            end
        end

        for i, kp in ipairs(kps) do
            local nx, ny = self:_kpToNorm(kp)
            local isPrimary = (i == s.selection.primary)
            local isSel = self:_isSelected(i)
            local isHovered = (i == hoveredIdx and not isSel)

            if isPrimary then
                local ring = U.poolAcquire(self._dotPool, da)
                U.setupRing(ring, nx, ny, C.SEL_RING_PX, T.BrightGold, 1.5, 0.35, 5)
                local dot = U.poolAcquire(self._dotPool, da)
                U.setupDot(dot, nx, ny, C.DOT_SEL_PX, T.BrightGold, 6)
            elseif isSel then
                local ring = U.poolAcquire(self._dotPool, da)
                U.setupRing(ring, nx, ny, C.SEL_RING_PX - 2, T.Gold, 1, 0.5, 5)
                local dot = U.poolAcquire(self._dotPool, da)
                U.setupDot(dot, nx, ny, C.DOT_MULTI_PX, T.Gold, 6)
            elseif isHovered then
                local dot = U.poolAcquire(self._dotPool, da)
                U.setupDot(dot, nx, ny, C.DOT_HOVER_PX, T.Gold, 6)
            else
                local dot = U.poolAcquire(self._dotPool, da)
                U.setupDot(dot, nx, ny, C.DOT_PX, T.Gold, 6)
            end
        end

        -- Envelope handles: stems and ticks on the primary keypoint.
        if s.envelopeEnabled and s.selection.primary then
            local pri = s.selection.primary
            local kp = kps[pri]
            if kp then
                local knx, kny = self:_kpToNorm(kp)
                if kp.envelope > 0 then
                    local _, tNy = U.dataToNorm(self._view, kp.time, kp.value + kp.envelope, s.rangeMin, s.rangeMax)
                    local _, bNy = U.dataToNorm(self._view, kp.time, kp.value - kp.envelope, s.rangeMin, s.rangeMax)

                    if tNy >= -0.05 and tNy <= 1.05 then
                        local stem = U.poolAcquire(self._linePool, da)
                        U.setupLine(
                            stem,
                            knx,
                            U.clamp(kny, 0, 1),
                            knx,
                            U.clamp(tNy, 0, 1),
                            T.MutedGold,
                            3,
                            0.1,
                            absW,
                            absH,
                            self._uiScale
                        )
                        stem.ZIndex = 3
                        local tC = U.clamp(tNy, -0.02, 1.02)
                        local tick = U.poolAcquire(self._dotPool, da)
                        U.setupBar(tick, knx, tC, C.ENV_BAR_H, C.ENV_BAR_W, T.BrightGold, 0, 7)
                    end
                    if bNy >= -0.05 and bNy <= 1.05 then
                        local stem = U.poolAcquire(self._linePool, da)
                        U.setupLine(
                            stem,
                            knx,
                            U.clamp(kny, 0, 1),
                            knx,
                            U.clamp(bNy, 0, 1),
                            T.MutedGold,
                            3,
                            0.1,
                            absW,
                            absH,
                            self._uiScale
                        )
                        stem.ZIndex = 3
                        local bC = U.clamp(bNy, -0.02, 1.02)
                        local tick = U.poolAcquire(self._dotPool, da)
                        U.setupBar(tick, knx, bC, C.ENV_BAR_H, C.ENV_BAR_W, T.BrightGold, 0, 7)
                    end
                else
                    local topNy = kny - C.ENV_ZERO_OFFSET
                    local botNy = kny + C.ENV_ZERO_OFFSET
                    local stemUp = U.poolAcquire(self._linePool, da)
                    U.setupLine(stemUp, knx, kny, knx, topNy, T.MutedGold, 3, 0.1, absW, absH, self._uiScale)
                    stemUp.ZIndex = 3
                    local tickUp = U.poolAcquire(self._dotPool, da)
                    U.setupBar(tickUp, knx, topNy, C.ENV_BAR_H, C.ENV_ZERO_BAR_W, T.DarkGold, 0, 7)
                    local stemDown = U.poolAcquire(self._linePool, da)
                    U.setupLine(stemDown, knx, kny, knx, botNy, T.MutedGold, 3, 0.1, absW, absH, self._uiScale)
                    stemDown.ZIndex = 3
                    local tickDown = U.poolAcquire(self._dotPool, da)
                    U.setupBar(tickDown, knx, botNy, C.ENV_BAR_H, C.ENV_ZERO_BAR_W, T.DarkGold, 0, 7)
                end
            end
        end

        if s.handlesEnabled and s.selection.primary then
            local kp = kps[s.selection.primary]
            if kp then
                local knx, kny = self:_kpToNorm(kp)
                if s.selection.primary < #kps then
                    local hnx, hny = U.dataToNorm(
                        self._view,
                        kp.time + kp.handleOutX,
                        kp.value + kp.handleOutY,
                        s.rangeMin,
                        s.rangeMax
                    )
                    local hLine = U.poolAcquire(self._linePool, da)
                    if U.setupLine(hLine, knx, kny, hnx, hny, T.DarkGold, 1, 0.3, absW, absH, self._uiScale) then
                        hLine.ZIndex = 3
                    end
                    local hDot = U.poolAcquire(self._dotPool, da)
                    U.setupDot(hDot, U.clamp(hnx, -0.02, 1.02), U.clamp(hny, -0.02, 1.02), C.HANDLE_PX, T.SliderFill, 7)
                end
                if s.selection.primary > 1 then
                    local hnx, hny = U.dataToNorm(
                        self._view,
                        kp.time + kp.handleInX,
                        kp.value + kp.handleInY,
                        s.rangeMin,
                        s.rangeMax
                    )
                    local hLine = U.poolAcquire(self._linePool, da)
                    if U.setupLine(hLine, knx, kny, hnx, hny, T.DarkGold, 1, 0.3, absW, absH, self._uiScale) then
                        hLine.ZIndex = 3
                    end
                    local hDot = U.poolAcquire(self._dotPool, da)
                    U.setupDot(hDot, U.clamp(hnx, -0.02, 1.02), U.clamp(hny, -0.02, 1.02), C.HANDLE_PX, T.SliderFill, 7)
                end
            end
        end
    end

    function GraphEditor:_drawGrid(absW, absH)
        local T = self._T
        local s = self._state
        local ll = self._lineLayer
        local al = self._axisLayer

        local visTimeMin = 0
        local visTimeMax = 1
        local dataRange = math.max(0.001, s.rangeMax - s.rangeMin)
        local visValMin = s.rangeMin
        local visValMax = s.rangeMax

        local xRange = visTimeMax - visTimeMin
        local xStepLine = U.niceStep(xRange)
        local xStepLabel = xStepLine
        local xLabelMax = 8
        while xRange / xStepLabel > xLabelMax do
            xStepLabel = xStepLabel * 2
        end
        local xStart = math.ceil(visTimeMin / xStepLine) * xStepLine
        local xSafety = 0
        while xStart <= visTimeMax + xStepLine * 0.01 and xSafety < 50 do
            xSafety = xSafety + 1
            local nx = xStart
            if nx >= -0.02 and nx <= 1.02 then
                local line = U.poolAcquire(self._linePool, ll)
                U.setupLine(line, nx, 0, nx, 1, T.DarkGold, 1, C.GRID_ALPHA, absW, absH, self._uiScale)
                local onLabelStep = math.abs(xStart / xStepLabel - math.floor(xStart / xStepLabel + 0.5)) < 0.001
                if onLabelStep then
                    local label = U.poolAcquireLabel(self._labelPool, al)
                    label.Text = U.fmtVal(xStart)
                    label.TextColor3 = T.DarkGold
                    self:_gridLabelFont(label, T)
                    label.TextSize = self._gridLabelSize
                    label.Size = UDim2.new(0, 30, 0, 14)
                    label.Position = UDim2.new(0, C.DRAW_PAD.left + nx * absW / self._uiScale - 15, 1, -16)
                    label.TextXAlignment = Enum.TextXAlignment.Center
                    label.ZIndex = 4
                end
            end
            xStart = xStart + xStepLine
        end
        local yRange = visValMax - visValMin
        local yStepLine = U.niceStep(yRange)
        local yStepLabel = yStepLine
        local yLabelMax = 6
        while yRange / yStepLabel > yLabelMax do
            yStepLabel = yStepLabel * 2
        end
        local yStart = math.ceil(visValMin / yStepLine) * yStepLine
        local drawnCount = 0
        while yStart <= visValMax + yStepLine * 0.01 and drawnCount < 50 do
            drawnCount = drawnCount + 1
            local _, ny = U.dataToNorm(self._view, 0, yStart, s.rangeMin, s.rangeMax)
            if ny >= -0.01 and ny <= 1.01 then
                local isZero = math.abs(yStart) < yStepLine * 0.001
                local lineColor = isZero and T.MutedGold or T.DarkGold
                local lineAlpha = isZero and C.GRID_ZERO_ALPHA or C.GRID_ALPHA
                local lineThick = isZero and 2 or 1
                local line = U.poolAcquire(self._linePool, ll)
                U.setupLine(line, 0, ny, 1, ny, lineColor, lineThick, lineAlpha, absW, absH, self._uiScale)
                local onLabelStep = math.abs(yStart / yStepLabel - math.floor(yStart / yStepLabel + 0.5)) < 0.001
                local txt = U.fmtVal(yStart)
                if onLabelStep then
                    local label = U.poolAcquireLabel(self._labelPool, al)
                    label.Text = txt
                    label.TextColor3 = isZero and T.MutedGold or T.DarkGold
                    self:_gridLabelFont(label, T)
                    label.TextSize = self._gridLabelSize
                    label.Size = UDim2.new(0, C.GRID_LABEL_Y_W, 0, 14)
                    label.Position = UDim2.new(0, 1, 0, C.DRAW_PAD.top + ny * absH / self._uiScale - 7)
                    label.TextXAlignment = Enum.TextXAlignment.Right
                    label.ZIndex = 4
                end
            end
            yStart = yStart + yStepLine
        end
    end

    function GraphEditor:_drawLin(absW, absH)
        local T = self._T
        local kps = self._state.keypoints
        local ll = self._lineLayer
        for i = 1, #kps - 1 do
            local nx1, ny1 = self:_kpToNorm(kps[i])
            local nx2, ny2 = self:_kpToNorm(kps[i + 1])
            local r = { U.clipLine(nx1, ny1, nx2, ny2) }
            if r[1] then
                local line = U.poolAcquire(self._linePool, ll)
                U.setupLine(line, r[1], r[2], r[3], r[4], T.BrightGold, C.CURVE_PX, 0.1, absW, absH, self._uiScale)
            end
        end
    end

    -- BEZIER_SEGS (120) points spread over the sub-curves, at least 10 each, so many
    -- keypoints add points rather than lose smoothness.
    function GraphEditor:_drawBez(absW, absH)
        local T = self._T
        local kps = self._state.keypoints
        local ll = self._lineLayer
        local s = self._state
        for i = 1, #kps - 1 do
            local k1, k2 = kps[i], kps[i + 1]
            local segs = math.max(10, math.floor(C.BEZIER_SEGS / math.max(1, #kps - 1)))
            local pnx, pny = self:_kpToNorm(k1)
            for si = 1, segs do
                local t = si / segs
                local cnx_t = U.cubicBez(t, k1.time, k1.time + k1.handleOutX, k2.time + k2.handleInX, k2.time)
                local cv = U.cubicBez(t, k1.value, k1.value + k1.handleOutY, k2.value + k2.handleInY, k2.value)
                local cnx, cny = U.dataToNorm(self._view, cnx_t, cv, s.rangeMin, s.rangeMax)
                local r = { U.clipLine(pnx, pny, cnx, cny) }
                if r[1] then
                    local line = U.poolAcquire(self._linePool, ll)
                    U.setupLine(line, r[1], r[2], r[3], r[4], T.BrightGold, C.CURVE_PX, 0.1, absW, absH, self._uiScale)
                end
                pnx, pny = cnx, cny
            end
        end
    end

    -- Linear envelope band: ENV_STRIPS_PER_SEG strips per unit width (at least 2), each a
    -- rectangle at its trapezoid's outer bounds; the small steps left hide under the 0.88
    -- alpha and 0.002 padding.
    function GraphEditor:_drawEnv(absW, absH)
        local T = self._T
        local kps = self._state.keypoints
        local ll = self._lineLayer
        local s = self._state

        local hasEnv = false
        for _, kp in ipairs(kps) do
            if kp.envelope > 0 then
                hasEnv = true
                break
            end
        end
        if not hasEnv then
            return
        end

        for seg = 1, #kps - 1 do
            local k1, k2 = kps[seg], kps[seg + 1]
            if k1.envelope <= 0 and k2.envelope <= 0 then
                continue
            end

            local t1, t2 = k1.time, k2.time
            local segW = t2 - t1
            if segW <= 0 then
                continue
            end

            local strips = math.max(2, math.ceil(C.ENV_STRIPS_PER_SEG * segW))
            for si = 0, strips - 1 do
                local a1 = si / strips
                local a2 = (si + 1) / strips
                local st1 = U.lerp(t1, t2, a1)
                local st2 = U.lerp(t1, t2, a2)
                local val1 = U.lerp(k1.value, k2.value, a1)
                local val2 = U.lerp(k1.value, k2.value, a2)
                local env1 = U.lerp(k1.envelope, k2.envelope, a1)
                local env2 = U.lerp(k1.envelope, k2.envelope, a2)

                local _, topNy1 = U.dataToNorm(self._view, st1, val1 + env1, s.rangeMin, s.rangeMax)
                local _, botNy1 = U.dataToNorm(self._view, st1, val1 - env1, s.rangeMin, s.rangeMax)
                local _, topNy2 = U.dataToNorm(self._view, st2, val2 + env2, s.rangeMin, s.rangeMax)
                local _, botNy2 = U.dataToNorm(self._view, st2, val2 - env2, s.rangeMin, s.rangeMax)

                local nx1, _ = U.dataToNorm(self._view, st1, 0, s.rangeMin, s.rangeMax)
                local nx2b, _ = U.dataToNorm(self._view, st2, 0, s.rangeMin, s.rangeMax)

                local topNy = math.min(topNy1, topNy2)
                local botNy = math.max(botNy1, botNy2)
                topNy = U.clamp(topNy, 0, 1)
                botNy = U.clamp(botNy, 0, 1)
                local h = botNy - topNy
                if h < 0.0005 then
                    continue
                end

                local strip = U.poolAcquire(self._stripPool, ll)
                U.setupStrip(strip, nx1, topNy, nx2b - nx1 + 0.002, h + 0.002, T.DarkGold, 0.88, 1)
            end
        end

        for i = 1, #kps - 1 do
            if kps[i].envelope <= 0 and kps[i + 1].envelope <= 0 then
                continue
            end
            local nx1, tNy1 =
                U.dataToNorm(self._view, kps[i].time, kps[i].value + kps[i].envelope, s.rangeMin, s.rangeMax)
            local nx2, tNy2 = U.dataToNorm(
                self._view,
                kps[i + 1].time,
                kps[i + 1].value + kps[i + 1].envelope,
                s.rangeMin,
                s.rangeMax
            )
            local _, bNy1 =
                U.dataToNorm(self._view, kps[i].time, kps[i].value - kps[i].envelope, s.rangeMin, s.rangeMax)
            local _, bNy2 = U.dataToNorm(
                self._view,
                kps[i + 1].time,
                kps[i + 1].value - kps[i + 1].envelope,
                s.rangeMin,
                s.rangeMax
            )

            local r1 = { U.clipLine(nx1, tNy1, nx2, tNy2) }
            if r1[1] then
                local line = U.poolAcquire(self._linePool, ll)
                U.setupLine(line, r1[1], r1[2], r1[3], r1[4], T.Gold, 1, 0.35, absW, absH, self._uiScale)
            end
            local r2 = { U.clipLine(nx1, bNy1, nx2, bNy2) }
            if r2[1] then
                local line = U.poolAcquire(self._linePool, ll)
                U.setupLine(line, r2[1], r2[2], r2[3], r2[4], T.Gold, 1, 0.35, absW, absH, self._uiScale)
            end
        end
    end

    -- As _drawEnv, centred on the bezier rather than the chord; the width still
    -- interpolates linearly between keypoints, as _toSeq samples it.
    function GraphEditor:_drawEnvBez(absW, absH)
        local T = self._T
        local kps = self._state.keypoints
        local ll = self._lineLayer
        local s = self._state

        local hasEnv = false
        for _, kp in ipairs(kps) do
            if kp.envelope > 0 then
                hasEnv = true
                break
            end
        end
        if not hasEnv then
            return
        end

        for seg = 1, #kps - 1 do
            local k1, k2 = kps[seg], kps[seg + 1]
            if k1.envelope <= 0 and k2.envelope <= 0 then
                continue
            end
            local segW = k2.time - k1.time
            if segW <= 0 then
                continue
            end

            local strips = math.max(2, math.ceil(C.ENV_STRIPS_PER_SEG * segW))
            for si = 0, strips - 1 do
                local a1 = si / strips
                local a2 = (si + 1) / strips
                local st1 = U.cubicBez(a1, k1.time, k1.time + k1.handleOutX, k2.time + k2.handleInX, k2.time)
                local st2 = U.cubicBez(a2, k1.time, k1.time + k1.handleOutX, k2.time + k2.handleInX, k2.time)
                local val1 = U.cubicBez(a1, k1.value, k1.value + k1.handleOutY, k2.value + k2.handleInY, k2.value)
                local val2 = U.cubicBez(a2, k1.value, k1.value + k1.handleOutY, k2.value + k2.handleInY, k2.value)
                local env1 = U.lerp(k1.envelope, k2.envelope, a1)
                local env2 = U.lerp(k1.envelope, k2.envelope, a2)

                local _, topNy1 = U.dataToNorm(self._view, st1, val1 + env1, s.rangeMin, s.rangeMax)
                local _, botNy1 = U.dataToNorm(self._view, st1, val1 - env1, s.rangeMin, s.rangeMax)
                local _, topNy2 = U.dataToNorm(self._view, st2, val2 + env2, s.rangeMin, s.rangeMax)
                local _, botNy2 = U.dataToNorm(self._view, st2, val2 - env2, s.rangeMin, s.rangeMax)

                local nx1 = U.dataToNorm(self._view, st1, 0, s.rangeMin, s.rangeMax)
                local nx2b = U.dataToNorm(self._view, st2, 0, s.rangeMin, s.rangeMax)

                local topNy = math.min(topNy1, topNy2)
                local botNy = math.max(botNy1, botNy2)
                topNy = U.clamp(topNy, 0, 1)
                botNy = U.clamp(botNy, 0, 1)
                local h = botNy - topNy
                if h < 0.0005 then
                    continue
                end

                local strip = U.poolAcquire(self._stripPool, ll)
                U.setupStrip(strip, nx1, topNy, nx2b - nx1 + 0.002, h + 0.002, T.DarkGold, 0.88, 1)
            end
        end
    end
end
