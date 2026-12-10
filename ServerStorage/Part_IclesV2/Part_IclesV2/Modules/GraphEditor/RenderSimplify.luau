--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    RenderSimplify mixin: the Simplify popover: RDP reduction, error measurement, Minimize and the live
    preview.
]]

local U = require(script.Parent.Util)

return function(GraphEditor)
    -- Opening clears the preview anchor; closing without Minimize cancels, restoring the
    -- curve from before the slider moved.
    function GraphEditor:_toggleSimplifyPanel()
        local vis = not self._simpPanel.Visible
        self._simpPanel.Visible = vis
        if vis then
            self._simpOrigKps = nil
            self._simpOrigSamples = nil
            self._simpSliderValue = 0
            self._simpSliderThumb.Position = UDim2.new(0, 0, 0.5, 0)
            self._simpDevLabel.Text = ""
        else
            if self._simpOrigKps then
                self._state.keypoints = self:_deepCopyKps(self._simpOrigKps)
                self:_redraw()
                self:_tryPreview()
            end
            self._simpOrigKps = nil
            self._simpOrigSamples = nil
        end
    end

    function GraphEditor:_onSimpSliderInput(inputPos)
        if not self._simpSliderTrack then
            return
        end
        local trackPos = self._simpSliderTrack.AbsolutePosition
        local trackSize = self._simpSliderTrack.AbsoluteSize
        if trackSize.X < 1 then
            return
        end
        local fraction = U.clamp((inputPos.X - trackPos.X) / trackSize.X, 0, 1)
        self._simpSliderValue = fraction
        self._simpSliderThumb.Position = UDim2.new(fraction, 0, 0.5, 0)
        self:_previewReduce(fraction)
    end

    function GraphEditor:_sampleCurve(n, kps)
        local s = self._state
        kps = kps or s.keypoints
        local samples = {}
        if s.handlesEnabled then
            samples = U.sampleBezier(kps, n)
        else
            for si = 0, n do
                local t = si / n
                local val = kps[#kps].value
                for i = 1, #kps - 1 do
                    if t >= kps[i].time and (t <= kps[i + 1].time or i == #kps - 1) then
                        local k1, k2 = kps[i], kps[i + 1]
                        local sr = k2.time - k1.time
                        local lt = sr > 0 and ((t - k1.time) / sr) or 0
                        val = U.lerp(k1.value, k2.value, U.clamp(lt, 0, 1))
                        break
                    end
                end
                table.insert(samples, { time = t, value = val })
            end
        end
        return samples
    end

    function GraphEditor:_measureError(samples, simplified)
        local maxErr = 0
        for _, s in ipairs(samples) do
            local val = simplified[#simplified].value
            for i = 1, #simplified - 1 do
                if s.time >= simplified[i].time and (s.time <= simplified[i + 1].time or i == #simplified - 1) then
                    local sr = simplified[i + 1].time - simplified[i].time
                    local lt = sr > 0 and ((s.time - simplified[i].time) / sr) or 0
                    val = U.lerp(simplified[i].value, simplified[i + 1].value, U.clamp(lt, 0, 1))
                    break
                end
            end
            maxErr = math.max(maxErr, math.abs(s.value - val))
        end
        return maxErr
    end

    function GraphEditor:_rdpSimplify(kps, epsilon)
        if #kps <= 2 then
            local result = {}
            for i = 1, #kps do
                table.insert(result, i)
            end
            return result
        end
        -- epsilon is in value units; time is scaled by the value range so both axes share
        -- them, or the slider's effect would depend on the range.
        local valRange = math.max(1e-9, (self._state.rangeMax or 1) - (self._state.rangeMin or 0))

        -- Distance from p to the segment ls..le (point distance when it has no length),
        -- time scaled as above.
        local function perpDist(p, ls, le)
            local pt, lst, let = p.time * valRange, ls.time * valRange, le.time * valRange
            local dx = let - lst
            local dy = le.value - ls.value
            local len2 = dx * dx + dy * dy
            if len2 < 1e-20 then
                local ddx = pt - lst
                local ddy = p.value - ls.value
                return math.sqrt(ddx * ddx + ddy * ddy)
            end
            return math.abs(dy * pt - dx * p.value + let * ls.value - le.value * lst) / math.sqrt(len2)
        end

        local keep = {}
        keep[1] = true
        keep[#kps] = true

        local function rdp(startIdx, endIdx)
            local maxDist, maxIdx = 0, 0
            for i = startIdx + 1, endIdx - 1 do
                local d = perpDist(kps[i], kps[startIdx], kps[endIdx])
                if d > maxDist then
                    maxDist = d
                    maxIdx = i
                end
            end
            if maxDist > epsilon then
                keep[maxIdx] = true
                rdp(startIdx, maxIdx)
                rdp(maxIdx, endIdx)
            end
        end

        rdp(1, #kps)

        local result = {}
        for i = 1, #kps do
            if keep[i] then
                table.insert(result, i)
            end
        end
        return result
    end

    function GraphEditor:_deepCopyKps(kps)
        local copy = {}
        for _, kp in ipairs(kps) do
            table.insert(copy, {
                time = kp.time,
                value = kp.value,
                envelope = kp.envelope,
                handleInX = kp.handleInX,
                handleInY = kp.handleInY,
                handleOutX = kp.handleOutX,
                handleOutY = kp.handleOutY
            })
        end
        return copy
    end

    function GraphEditor:_buildSimplified(keepIndices, srcKps)
        local simplified = {}
        for _, idx in ipairs(keepIndices) do
            local kp = srcKps[idx]
            table.insert(simplified, {
                time = kp.time,
                value = kp.value,
                envelope = kp.envelope,
                handleInX = kp.handleInX or -0.05,
                handleInY = kp.handleInY or 0,
                handleOutX = kp.handleOutX or 0.05,
                handleOutY = kp.handleOutY or 0
            })
        end
        return simplified
    end

    -- Bisects the RDP epsilon for the largest one whose result stays within tolerance (5%
    -- of the range, at least 0.01) over 200 samples. In bezier mode the error is measured
    -- on straight lines, so it is approximate.
    function GraphEditor:_minimize()
        local s = self._state
        local kps = s.keypoints
        if #kps <= 2 then
            self:_showActionPopup("Already minimal")
            return
        end

        self:_pushUndo()
        local origCount = #kps

        local samples = self:_sampleCurve(200, kps)
        local valRange = s.rangeMax - s.rangeMin
        local tolerance = math.max(0.01, valRange * 0.05)

        local lo, hi = 0, valRange
        local bestKps = kps

        for _ = 1, 30 do
            local mid = (lo + hi) / 2
            local keepIndices = self:_rdpSimplify(kps, mid)
            local simplified = self:_buildSimplified(keepIndices, kps)
            local maxError = self:_measureError(samples, simplified)
            if maxError <= tolerance then
                bestKps = simplified
                lo = mid
            else
                hi = mid
            end
        end

        if #bestKps >= origCount then
            self:_showActionPopup("Already minimal")
        else
            s.keypoints = bestKps
            if not s.handlesEnabled then
                self:_initLinearHandles()
            end
            self:_showActionPopup("Reduced to " .. #bestKps .. " keypoints")
        end

        self:_clearSelection()
        self:_hideEditPanel()
        self:_layoutEditPanel()
        self:_adaptRange()
        self:_redraw()
        self:_tryPreview()

        self._simpPanel.Visible = false
        self._simpOrigKps = nil
        self._simpOrigSamples = nil
    end

    function GraphEditor:_previewReduce(fraction)
        if fraction <= 0.001 then
            if self._simpOrigKps then
                self._state.keypoints = self:_deepCopyKps(self._simpOrigKps)
                self:_redraw()
                self._simpDevLabel.Text = ""
            end
            return
        end

        if not self._simpOrigKps then
            self:_pushUndo()
            self._simpOrigKps = self:_deepCopyKps(self._state.keypoints)
            self._simpOrigSamples = self:_sampleCurve(200, self._simpOrigKps)
        end

        -- Cubic response (fraction^3): the fine end of the epsilon range takes most of
        -- the slider, and the collapse to 2 keypoints comes only near its end. Max
        -- epsilon is 15% of the range.
        local valRange = self._state.rangeMax - self._state.rangeMin
        local epsilon = (fraction ^ 3) * valRange * 0.15

        local keepIndices = self:_rdpSimplify(self._simpOrigKps, epsilon)
        local simplified = self:_buildSimplified(keepIndices, self._simpOrigKps)

        self._state.keypoints = simplified
        if not self._state.handlesEnabled then
            self:_initLinearHandles()
        end

        local maxErr = self:_measureError(self._simpOrigSamples, simplified)
        self._simpDevLabel.Text = string.format("Keypoints: %d  Max deviation: %.3f", #simplified, maxErr)
        self:_redraw()
    end
end
