--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    CurveSampling: reads Forge curve attributes and samples them into Part-Icles NumberSequences.
    Forge stores a curve with y falling from 1 to 0; alpha = 1 - ease(t).y is the forward progress.
    Forge's Speed_Curve time warp is baked into each graph's shape rather than Timescale, whose maths
    differs from Forge's dt scaling.

    API:
      deserializeForgeCurve(data)  -> flat {x, y} control points, or nil
      evalForgeCurveY(points, t), evalForgeAlpha(points, t), alphaAt(curveData, t, linearDefault)
      seqLerpCurved(startVal, endVal, curveData, maxKeypoints, warpFn)  value blend along alpha
      seqMotionFromCurve(distance, lifetime, curveData, samples, warpFn)  Speed graph from the motion curve's slope
      buildSpeedWarp(...)  -> warpFn, effective lifetime
      solveLifespan(...)   -> effective lifetime alone
      evalBezier3D, sample3DBezier, sampleAdaptive3D  3D path sampling for BezierConverter
      orientFromTangent_LookAt, orientFromTangent, unwrapAngles  path orientation helpers
]]

local CurveSampling = {}

-- Forge's curve when a *_Curve attribute is absent: an out-cubic, not linear. Anchors (0, 1)
-- and (1, 0) with handles (0.215, 0.39) and (0.355, 0).
local DEFAULT_BEZIER_POINTS = {
    { x = 0, y = 1 },
    { x = 0.215, y = 0.39 },
    { x = 0.355, y = 0 },
    { x = 1, y = 0 }
}

-- A *_Curve buffer holds 24 bytes per segment, six f32s (px, py, t1x, t1y, t2x, t2y); the
-- last segment is its anchor alone. Returns the flat point list, or nil.
function CurveSampling.deserializeForgeCurve(data)
    if not data then
        return nil
    end
    local buf
    if typeof(data) == "string" then
        buf = buffer.fromstring(data)
    elseif typeof(data) == "buffer" then
        buf = data
    else
        return nil
    end
    local len = buffer.len(buf)
    if len == 0 or len % 24 ~= 0 then
        return nil
    end
    local count = len / 24
    local points = {}
    for i = 0, count - 1 do
        local offset = i * 24
        points[#points + 1] = { x = buffer.readf32(buf, offset), y = buffer.readf32(buf, offset + 4) }
        if i ~= count - 1 then
            points[#points + 1] = { x = buffer.readf32(buf, offset + 8), y = buffer.readf32(buf, offset + 12) }
            points[#points + 1] = { x = buffer.readf32(buf, offset + 16), y = buffer.readf32(buf, offset + 20) }
        end
    end
    return points
end

local function _cubicBez(a, b, c, d, s)
    local u = 1 - s
    return u * u * u * a + 3 * u * u * s * b + 3 * u * s * s * c + s * s * s * d
end

-- Eased y at time t: Newton steps find s where x(s) = t. Not clamped; the control points
-- decide the range.
function CurveSampling.evalForgeCurveY(points, t)
    t = math.clamp(t, 0, 1)
    local segCount = math.floor((#points - 1) / 3)
    if segCount <= 0 then
        return t
    end
    local segIdx, segS = segCount, 1
    for k = 1, segCount do
        local startIdx = (k - 1) * 3 + 1
        local p0x = points[startIdx].x
        local p3x = points[startIdx + 3].x
        if t >= p0x and t <= p3x then
            segIdx = k
            segS = (p3x > p0x) and ((t - p0x) / (p3x - p0x)) or 0
            break
        end
    end
    local startIdx = (segIdx - 1) * 3 + 1
    local p0, p1, p2, p3 = points[startIdx], points[startIdx + 1], points[startIdx + 2], points[startIdx + 3]
    local s = segS
    for _ = 1, 6 do
        local x = _cubicBez(p0.x, p1.x, p2.x, p3.x, s)
        local dx = 3 * (1 - s) * (1 - s) * (p1.x - p0.x) + 6 * (1 - s) * s * (p2.x - p1.x) + 3 * s * s * (p3.x - p2.x)
        if dx == 0 then
            break
        end
        local ds = (x - t) / dx
        s = math.clamp(s - ds, 0, 1)
        if math.abs(ds) < 0.001 then
            break
        end
    end
    return _cubicBez(p0.y, p1.y, p2.y, p3.y, s)
end

-- Forward progress 1 - y at t; may leave [0, 1] for morph curves.
function CurveSampling.evalForgeAlpha(points, t)
    return 1 - CurveSampling.evalForgeCurveY(points, t)
end

-- Forge alpha at normalized t for a *_Curve attribute value. A missing curve falls back
-- to Forge's default out-cubic, or to linear when `linearDefault` is set (colour and
-- easing curves).
function CurveSampling.alphaAt(curveData, t, linearDefault)
    local points = CurveSampling.deserializeForgeCurve(curveData)
    if not points then
        if linearDefault then
            return math.clamp(t, 0, 1)
        end
        points = DEFAULT_BEZIER_POINTS
    end
    return CurveSampling.evalForgeAlpha(points, t)
end

-- value(t) = lerp(startVal, endVal, alpha(warp(t))). A NumberSequence holds at most 20
-- keypoints, so they sit at equal steps of accumulated change in alpha over 60 dense
-- samples: a warp that packs the change into a short window still gets keypoints there.
function CurveSampling.seqLerpCurved(startVal, endVal, curveData, maxKeypoints, warpFn)
    local points = CurveSampling.deserializeForgeCurve(curveData) or DEFAULT_BEZIER_POINTS
    startVal = startVal or 0
    endVal = endVal or startVal
    maxKeypoints = math.min(maxKeypoints or 20, 20)

    local DENSE = 60
    local rawT = table.create(DENSE)
    local rawAlpha = table.create(DENSE)
    for i = 1, DENSE do
        local t = (i - 1) / (DENSE - 1)
        local sampleT = warpFn and math.clamp(warpFn(t), 0, 1) or t
        rawT[i] = t
        rawAlpha[i] = CurveSampling.evalForgeAlpha(points, sampleT)
    end

    local cumVar = table.create(DENSE)
    cumVar[1] = 0
    for i = 2, DENSE do
        cumVar[i] = cumVar[i - 1] + math.abs(rawAlpha[i] - rawAlpha[i - 1])
    end
    local totalVar = cumVar[DENSE]

    local kp = {}
    kp[1] = NumberSequenceKeypoint.new(0, startVal + (endVal - startVal) * rawAlpha[1])
    if totalVar > 0 and maxKeypoints > 2 then
        local denom = maxKeypoints - 1
        for k = 2, maxKeypoints - 1 do
            local target = (k - 1) / denom * totalVar
            local idx = 2
            for i = 2, DENSE do
                if cumVar[i] >= target then
                    idx = i
                    break
                end
            end
            local prev = cumVar[idx - 1]
            local span = cumVar[idx] - prev
            local frac = (span > 0) and (target - prev) / span or 0
            local tInterp = rawT[idx - 1] + (rawT[idx] - rawT[idx - 1]) * frac
            local alphaInterp = rawAlpha[idx - 1] + (rawAlpha[idx] - rawAlpha[idx - 1]) * frac
            -- NumberSequence rejects keypoints at the same time.
            if not kp[k - 1] or tInterp > kp[k - 1].Time + 0.0001 then
                kp[#kp + 1] = NumberSequenceKeypoint.new(tInterp, startVal + (endVal - startVal) * alphaInterp)
            end
        end
    end
    kp[#kp + 1] = NumberSequenceKeypoint.new(1, startVal + (endVal - startVal) * rawAlpha[DENSE])
    return NumberSequence.new(kp)
end

-- Speed(t) = d alpha(warp(t)) / dt x distance / lifetime, by finite differences, so the
-- warp folds into the slope. A negative slope moves backward, as Forge's Lerp past its
-- ends does.
function CurveSampling.seqMotionFromCurve(distance, lifetime, curveData, samples, warpFn)
    samples = samples or 12
    if lifetime <= 0 or distance == 0 then
        return NumberSequence.new(0)
    end

    local points = CurveSampling.deserializeForgeCurve(curveData) or DEFAULT_BEZIER_POINTS

    local dt = 1 / (samples - 1)
    local alphas = table.create(samples)
    for i = 0, samples - 1 do
        local t = i * dt
        local sampleT = warpFn and math.clamp(warpFn(t), 0, 1) or t
        alphas[i + 1] = CurveSampling.evalForgeAlpha(points, sampleT)
    end

    local kp = {}
    for i = 1, samples do
        local t = (i - 1) * dt
        local dAlpha
        if i == 1 then
            dAlpha = (alphas[2] - alphas[1]) / dt
        elseif i == samples then
            dAlpha = (alphas[samples] - alphas[samples - 1]) / dt
        else
            dAlpha = (alphas[i + 1] - alphas[i - 1]) / (2 * dt)
        end
        local speed = dAlpha * distance / lifetime
        kp[i] = NumberSequenceKeypoint.new(t, speed)
    end
    return NumberSequence.new(kp)
end

-- Forge's speed at real time R: Speed_Start to Speed_End along Speed_Curve over
-- Speed_Duration, then held.
local function _buildSpeedAt(speedStart, speedEnd, curveData, speedDuration)
    speedDuration = math.max(speedDuration or 0.1, 0.001)
    local points = CurveSampling.deserializeForgeCurve(curveData)
    local hasCurve = points and #points >= 4
    return function(realT)
        if realT >= speedDuration then
            return speedEnd
        end
        if realT <= 0 then
            return speedStart
        end
        local alpha
        if hasCurve then
            alpha = CurveSampling.evalForgeAlpha(points, realT / speedDuration)
        else
            alpha = realT / speedDuration
        end
        return speedStart + (speedEnd - speedStart) * alpha
    end,
        speedDuration
end

-- Midpoint-rule integral of speed over the ramp: area, running sums, step.
local function _integrateRamp(speedAt, speedDuration, steps)
    steps = steps or 64
    local rampSubdt = speedDuration / steps
    local rampCum = table.create(steps + 1)
    rampCum[1] = 0
    local sum = 0
    for i = 1, steps do
        sum = sum + speedAt((i - 0.5) * rampSubdt) * rampSubdt
        rampCum[i + 1] = sum
    end
    return sum, rampCum, rampSubdt
end

-- Forge's visible lifespan. A particle dies when its size tween's elapsed time reaches
-- duration and the speed tween (only when Speed_Start ~= Speed_End, lasting
-- Speed_Duration) is over; a speed at or below 0 then ends it at once.
--   1. constant speed above 0: duration / speed
--   2. constant speed at or below 0: about 0
--   3. ramp ending above 0: max(time to cover duration, Speed_Duration)
--   4. ramp ending at or below 0: Speed_Duration
local function _solveTeff(speedAt, speedStart, speedEnd, speedDuration, duration)
    local rampArea, rampCum, rampSubdt = _integrateRamp(speedAt, speedDuration, 64)
    -- Regime 4.
    if speedStart ~= speedEnd and speedEnd <= 0 then
        return speedDuration, rampArea
    end
    -- Regime 2.
    if speedStart == speedEnd and speedEnd <= 0 then
        return 0.001, rampArea
    end
    local Tsize
    if rampArea >= duration then
        for i = 1, #rampCum - 1 do
            if rampCum[i + 1] >= duration then
                local prev = rampCum[i]
                local frac = (duration - prev) / (rampCum[i + 1] - prev)
                Tsize = (i - 1 + frac) * rampSubdt
                break
            end
        end
        Tsize = Tsize or speedDuration
    else
        -- speedEnd > 0 here: regimes 2 and 4 returned.
        Tsize = speedDuration + (duration - rampArea) / speedEnd
    end
    -- Regime 3.
    if speedStart ~= speedEnd and Tsize < speedDuration then
        return speedDuration, rampArea
    end
    -- Regime 1.
    return Tsize, rampArea
end

-- Effective lifespan alone, for each end of a Lifetime range (one ratio on the mean is
-- off at the extremes).
function CurveSampling.solveLifespan(speedStart, speedEnd, curveData, speedDuration, duration)
    if speedStart == 1 and speedEnd == 1 and not curveData then
        return duration
    end
    if not duration or duration <= 0 then
        duration = 1
    end
    local speedAt = _buildSpeedAt(speedStart, speedEnd, curveData, speedDuration)
    local Teff = _solveTeff(speedAt, speedStart, speedEnd, math.max(speedDuration or 0.1, 0.001), duration)
    return Teff
end

-- Returns warpFn, effective lifetime. Forge advances its size, transparency, rotation and
-- motion tweens by dt x speed; warpFn maps normalized life to their normalized progress,
-- and the caller sets Lifetime to the effective lifetime. Speed 1 with no curve gives the
-- identity.
function CurveSampling.buildSpeedWarp(speedStart, speedEnd, curveData, speedDuration, duration)
    if speedStart == 1 and speedEnd == 1 and not curveData then
        return function(t)
            return t
        end, duration
    end
    if not duration or duration <= 0 then
        duration = 1
    end
    speedDuration = math.max(speedDuration or 0.1, 0.001)

    local speedAt = _buildSpeedAt(speedStart, speedEnd, curveData, speedDuration)
    local Teff = _solveTeff(speedAt, speedStart, speedEnd, speedDuration, duration)

    -- elapsed is clamped to [0, duration] each step as in Forge, so a speed that turns
    -- negative stays in step with Forge's progress.
    local STEPS = 128
    local subdt = Teff / STEPS
    local lookup = table.create(STEPS + 1)
    lookup[1] = 0
    local elapsed = 0
    for i = 1, STEPS do
        elapsed = math.clamp(elapsed + speedAt((i - 0.5) * subdt) * subdt, 0, duration)
        lookup[i + 1] = elapsed
    end

    local warpFn = function(tNorm)
        if tNorm <= 0 then
            return 0
        end
        if tNorm >= 1 then
            return math.clamp(lookup[STEPS + 1] / duration, 0, 1)
        end
        local idx = tNorm * STEPS
        local lo = math.floor(idx)
        local frac = idx - lo
        local loVal = lookup[lo + 1]
        local hiVal = lookup[lo + 2]
        return math.clamp((loVal + (hiVal - loVal) * frac) / duration, 0, 1)
    end

    return warpFn, Teff
end

-- 3D bezier paths, for BezierConverter.

-- Position at t in [0, 1] on a flat list of cubic segments {anchor, out handle, in
-- handle, next anchor}.
function CurveSampling.evalBezier3D(points, t)
    local segCount = math.floor((#points - 1) / 3)
    if segCount <= 0 then
        return points[1] or Vector3.zero
    end
    t = math.clamp(t, 0, 1)
    local scaled = t * segCount
    local segIdx = math.min(math.floor(scaled), segCount - 1)
    local u = scaled - segIdx
    if t == 1 then
        segIdx = segCount - 1
        u = 1
    end
    local startIdx = segIdx * 3 + 1
    local p0 = points[startIdx]
    local p1 = points[startIdx + 1]
    local p2 = points[startIdx + 2]
    local p3 = points[startIdx + 3]
    local oneMinusU = 1 - u
    return p0 * (oneMinusU * oneMinusU * oneMinusU)
        + p1 * (3 * oneMinusU * oneMinusU * u)
        + p2 * (3 * oneMinusU * u * u)
        + p3 * (u * u * u)
end

-- Arc length to parametric t, so a uniform sweep moves at uniform speed along the path.
-- Returns arcToT(s).
local function _buildArcLookup(points, density)
    density = density or 64
    local cum = table.create(density + 1)
    cum[1] = 0
    local prev = CurveSampling.evalBezier3D(points, 0)
    for i = 1, density do
        local t = i / density
        local cur = CurveSampling.evalBezier3D(points, t)
        cum[i + 1] = cum[i] + (cur - prev).Magnitude
        prev = cur
    end
    local total = cum[density + 1]
    return function(s)
        if total <= 0 then
            return s
        end
        if s <= 0 then
            return 0
        end
        if s >= 1 then
            return 1
        end
        local target = s * total
        local lo, hi = 1, density + 1
        while lo + 1 < hi do
            local mid = math.floor((lo + hi) / 2)
            if cum[mid] <= target then
                lo = mid
            else
                hi = mid
            end
        end
        local span = cum[hi] - cum[lo]
        local frac = (span > 0) and ((target - cum[lo]) / span) or 0
        return ((lo - 1) + frac) / density
    end
end

-- positions[i], tangents[i] at `samples` uniform t, applied in Forge's order: arc length,
-- then Easing_Curve, then the speed warp. Tangents are central differences.
function CurveSampling.sample3DBezier(points, samples, easingCurveData, warpFn, arcSpace)
    samples = samples or 12
    local easingPoints = easingCurveData and CurveSampling.deserializeForgeCurve(easingCurveData)
    local arcToT = arcSpace and _buildArcLookup(points, 64) or nil
    local positions = table.create(samples)
    local tangents = table.create(samples)
    local dt = 1 / (samples - 1)

    for i = 1, samples do
        local t = (i - 1) * dt
        if warpFn then
            t = math.clamp(warpFn(t), 0, 1)
        end
        local alpha
        if easingPoints and #easingPoints >= 4 then
            alpha = math.clamp(CurveSampling.evalForgeAlpha(easingPoints, t), 0, 1)
        else
            alpha = t
        end
        if arcToT then
            alpha = arcToT(alpha)
        end
        positions[i] = CurveSampling.evalBezier3D(points, alpha)
    end

    for i = 1, samples do
        if i == 1 then
            tangents[i] = (positions[2] - positions[1]) / dt
        elseif i == samples then
            tangents[i] = (positions[samples] - positions[samples - 1]) / dt
        else
            tangents[i] = (positions[i + 1] - positions[i - 1]) / (2 * dt)
        end
    end

    return positions, tangents
end

-- CFrame whose LookVector (-Z) runs along `tangent`, as Forge's CFrame.lookAt does.
function CurveSampling.orientFromTangent_LookAt(tangent)
    if tangent.Magnitude < 0.001 then
        return CFrame.identity
    end
    return CFrame.lookAt(Vector3.zero, tangent.Unit)
end

-- Up to 20 keypoints at equal steps of accumulated tangent turn: dense at bends, sparse
-- on straights. Returns t values, positions, tangents.
function CurveSampling.sampleAdaptive3D(points, maxKeypoints, easingCurveData, warpFn, arcSpace)
    maxKeypoints = math.min(maxKeypoints or 20, 20)
    local DENSE = 60
    local positions, tangents = CurveSampling.sample3DBezier(points, DENSE, easingCurveData, warpFn, arcSpace)

    local cumVar = table.create(DENSE)
    cumVar[1] = 0
    for i = 2, DENSE do
        local prev = tangents[i - 1]
        local cur = tangents[i]
        local pm, cm = prev.Magnitude, cur.Magnitude
        local angleDelta = 0
        if pm > 1e-6 and cm > 1e-6 then
            local cosA = math.clamp((prev / pm):Dot(cur / cm), -1, 1)
            angleDelta = math.acos(cosA)
        end
        cumVar[i] = cumVar[i - 1] + angleDelta
    end
    local totalVar = cumVar[DENSE]

    -- First and last keypoints at 0 and 1; NumberSequence rejects equal times.
    local out_t = { 0 }
    local out_positions = { positions[1] }
    local out_tangents = { tangents[1] }

    if totalVar > 1e-6 and maxKeypoints > 2 then
        local denom = maxKeypoints - 1
        for k = 2, maxKeypoints - 1 do
            local target = (k - 1) / denom * totalVar
            local idx = 2
            for i = 2, DENSE do
                if cumVar[i] >= target then
                    idx = i
                    break
                end
            end
            local prev = cumVar[idx - 1]
            local span = cumVar[idx] - prev
            local frac = (span > 0) and (target - prev) / span or 0
            local denseT_lo = (idx - 2) / (DENSE - 1)
            local denseT_hi = (idx - 1) / (DENSE - 1)
            local tInterp = denseT_lo + (denseT_hi - denseT_lo) * frac
            local posInterp = positions[idx - 1]:Lerp(positions[idx], frac)
            local tanInterp = tangents[idx - 1]:Lerp(tangents[idx], frac)
            if tInterp > out_t[#out_t] + 0.0001 then
                out_t[#out_t + 1] = tInterp
                out_positions[#out_positions + 1] = posInterp
                out_tangents[#out_tangents + 1] = tanInterp
            end
        end
    end

    if 1 > out_t[#out_t] + 0.0001 then
        out_t[#out_t + 1] = 1
        out_positions[#out_positions + 1] = positions[DENSE]
        out_tangents[#out_tangents + 1] = tangents[DENSE]
    end

    return out_t, out_positions, out_tangents
end

-- CFrame whose +Y runs along `tangent`; identity for a zero tangent, world X as up near
-- world Y.
function CurveSampling.orientFromTangent(tangent)
    if tangent.Magnitude < 0.001 then
        return CFrame.identity
    end
    local t = tangent.Unit
    local up = Vector3.yAxis
    if math.abs(t:Dot(up)) > 0.99 then
        up = Vector3.xAxis
    end
    local right = up:Cross(t).Unit
    return CFrame.fromMatrix(Vector3.zero, right, t)
end

-- Removes jumps above pi between neighbours by shifting the rest by 2 pi. Mutates and
-- returns.
function CurveSampling.unwrapAngles(values)
    local offset = 0
    for i = 2, #values do
        local diff = (values[i] + offset) - values[i - 1]
        if diff > math.pi then
            offset = offset - 2 * math.pi
        elseif diff < -math.pi then
            offset = offset + 2 * math.pi
        end
        values[i] = values[i] + offset
    end
    return values
end

return CurveSampling
