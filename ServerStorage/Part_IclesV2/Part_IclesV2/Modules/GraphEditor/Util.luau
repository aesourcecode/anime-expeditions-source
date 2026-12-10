--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    GraphEditor Util: stateless helpers: maths and snapping, bezier sampling and handle fitting, range
    fitting, line clipping, instance pools, the viewport transform, drawing primitives and UI
    constructors.
]]

local C = require(script.Parent.Constants)

local U = {}

-- Maths.

function U.clamp(x, lo, hi)
    return math.max(lo, math.min(hi, x))
end
function U.round(x, d)
    local m = 10 ^ (d or 3)
    return math.floor(x * m + 0.5) / m
end
function U.lerp(a, b, t)
    return a + (b - a) * t
end
function U.invY(y)
    return 1 - y
end

-- Ctrl snaps: time to 0.1 steps; value to a round step (1, 2 or 5 x 10^n) near a tenth of
-- the visible range, counted from 0 so 0 and round values stay reachable.
function U.snapTime(t, step)
    step = step or 0.1
    return math.floor(t / step + 0.5) * step
end
function U.snapValue(v, rangeMin, rangeMax, divisions)
    divisions = divisions or 10
    local rough = (rangeMax - rangeMin) / divisions
    if rough <= 0 then
        return v
    end
    -- The round step closest to `rough` on a log scale.
    local magnitude = 10 ^ math.floor(math.log10(rough))
    local step = magnitude
    for _, multiple in ipairs({ 2, 5, 10 }) do
        local candidate = magnitude * multiple
        if math.abs(math.log(candidate / rough)) < math.abs(math.log(step / rough)) then
            step = candidate
        end
    end
    return math.floor(v / step + 0.5) * step
end

function U.cubicBez(t, p0, p1, p2, p3)
    local u = 1 - t
    return u * u * u * p0 + 3 * u * u * t * p1 + 3 * u * t * t * p2 + t * t * t * p3
end

-- The handles' curve as about n {time, value} points: each segment's parameter is swept
-- for the true 2D points, as RenderDraw draws and _toSeq bakes it (uniform time would
-- ignore the handles' X easing). A running clamp guards small overhangs.
function U.sampleBezier(kps, n)
    local samples = {}
    local perSeg = math.max(3, math.ceil(n / math.max(1, #kps - 1)))
    local lastT = 0
    for i = 1, #kps - 1 do
        local k1, k2 = kps[i], kps[i + 1]
        local uStart = (i == 1) and 0 or 1
        for ui = uStart, perSeg do
            local u = ui / perSeg
            local ct = U.cubicBez(u, k1.time, k1.time + (k1.handleOutX or 0), k2.time + (k2.handleInX or 0), k2.time)
            local cv = U.cubicBez(u, k1.value, k1.value + k1.handleOutY, k2.value + k2.handleInY, k2.value)
            ct = U.clamp(ct, lastT, 1)
            lastT = ct
            table.insert(samples, { time = ct, value = cv })
        end
    end
    return samples
end

-- The handles' curve at time t, with the parameter taken as the time fraction of its
-- segment (X easing ignored): how a by-time bake laid its keypoints, and the cheap fit
-- test of Rendering._verifyBezierFit.
function U.bezierAtTime(kps, t)
    for i = 1, #kps - 1 do
        local k1, k2 = kps[i], kps[i + 1]
        if t >= k1.time and (t <= k2.time or i == #kps - 1) then
            local sr = k2.time - k1.time
            local lt = sr > 0 and ((t - k1.time) / sr) or 0
            return U.cubicBez(U.clamp(lt, 0, 1), k1.value, k1.value + k1.handleOutY, k2.value + k2.handleInY, k2.value)
        end
    end
    return kps[1].value
end

-- Value at time t of points { time, value } in ascending time joined by lines (a curve's
-- samples, a graph's keypoints).
local function polylineAt(samples, t)
    for i = 2, #samples do
        local a, b = samples[i - 1], samples[i]
        if t <= b.time then
            local span = b.time - a.time
            if span <= 0 then
                return b.value
            end
            return U.lerp(a.value, b.value, U.clamp((t - a.time) / span, 0, 1))
        end
    end
    return samples[#samples].value
end

-- Fits stored handles (bezKps) to the graph saved beside them (seqKps: {time, value}): as
-- they are when the graph lies on their curve, moved when it is their curve scaled and
-- shifted (Resize, Retime, the Shifter), or nil when it is another curve (a paste, a
-- typed value, a clamp). A fit holds when every keypoint lies within FIT_ON of the span
-- from the moved curve, read as either bake lays keypoints. A graph of two keypoints also
-- needs the curve along its line (FIT_BACK).
local FIT_ON = 0.01
local FIT_BACK = 0.05

-- Least squares scale and shift taking `curve` (values at the keypoints) to the
-- keypoints' values.
local function scaleAndShift(seqKps, curve)
    local n = #seqKps
    local meanC, meanV = 0, 0
    for i = 1, n do
        meanC += curve[i]
        meanV += seqKps[i].value
    end
    meanC /= n
    meanV /= n
    local covariance, variance = 0, 0
    for i = 1, n do
        covariance += (curve[i] - meanC) * (seqKps[i].value - meanV)
        variance += (curve[i] - meanC) ^ 2
    end
    if variance < 1e-12 then
        return 1, meanV - meanC
    end
    local scale = covariance / variance
    return scale, meanV - scale * meanC
end

-- The largest gap between the keypoints and `curve` (values at them) taken by scale and
-- shift.
local function worstGap(seqKps, curve, scale, shift)
    local worst = 0
    for i, kp in ipairs(seqKps) do
        worst = math.max(worst, math.abs(curve[i] * scale + shift - kp.value))
    end
    return worst
end

-- Whether the curve's samples, taken by scale and shift, lie on the graph's lines; asked
-- of a graph of two keypoints only (see FIT_BACK).
local function liesAlong(seqKps, samples, scale, shift, tolerance)
    if #seqKps >= 3 then
        return true
    end
    for _, sample in ipairs(samples) do
        if math.abs(sample.value * scale + shift - polylineAt(seqKps, sample.time)) > tolerance then
            return false
        end
    end
    return true
end

function U.fitHandles(seqKps, bezKps)
    if #seqKps == 0 or #bezKps < 2 then
        return nil
    end
    local swept = U.sampleBezier(bezKps, 384)
    local byTime = {}
    for step = 0, 384 do
        local t = step / 384
        byTime[step + 1] = { time = t, value = U.bezierAtTime(bezKps, t) }
    end
    local vMin, vMax = math.huge, -math.huge
    for _, kp in ipairs(seqKps) do
        vMin = math.min(vMin, kp.value)
        vMax = math.max(vMax, kp.value)
    end
    local onTolerance = math.max(1e-3, (vMax - vMin) * FIT_ON)
    local backTolerance = math.max(1e-3, (vMax - vMin) * FIT_BACK)
    local readings = {}
    for index, samples in ipairs({ swept, byTime }) do
        local curve = {}
        for i, kp in ipairs(seqKps) do
            curve[i] = polylineAt(samples, kp.time)
        end
        readings[index] = { samples = samples, curve = curve }
        -- Drawn as they are, by either bake: kept untouched.
        if worstGap(seqKps, curve, 1, 0) <= onTolerance and liesAlong(seqKps, samples, 1, 0, backTolerance) then
            return bezKps
        end
    end
    local best, bestGap = nil, math.huge
    for _, reading in ipairs(readings) do
        local scale, shift = scaleAndShift(seqKps, reading.curve)
        local gap = worstGap(seqKps, reading.curve, scale, shift)
        if gap <= onTolerance and gap < bestGap and liesAlong(seqKps, reading.samples, scale, shift, backTolerance) then
            best, bestGap = { scale = scale, shift = shift }, gap
        end
    end
    if not best then
        return nil
    end
    local moved = {}
    for i, kp in ipairs(bezKps) do
        moved[i] = table.clone(kp)
        moved[i].value = kp.value * best.scale + best.shift
        moved[i].handleInY = (kp.handleInY or 0) * best.scale
        moved[i].handleOutY = (kp.handleOutY or 0) * best.scale
    end
    return moved
end

function U.niceStep(range)
    if range <= 0 then
        return 1
    end
    local rough = range / 5
    local pow = math.floor(math.log10(rough))
    local mag = 10 ^ pow
    local norm = rough / mag
    if norm <= 1 then
        return mag
    elseif norm <= 2 then
        return 2 * mag
    elseif norm <= 5 then
        return 5 * mag
    else
        return 10 * mag
    end
end

-- Tight [lo, hi] over every value +/- envelope and, with considerHandles, every handle
-- end. forceUnit also includes 0..1 (opening a normalized property); Fit passes false for
-- a tight crop.
function U.autoRange(kps, considerHandles, forceUnit)
    local lo, hi = math.huge, -math.huge
    for _, kp in ipairs(kps) do
        lo = math.min(lo, kp.value - math.abs(kp.envelope))
        hi = math.max(hi, kp.value + math.abs(kp.envelope))
        if considerHandles then
            if kp.handleInY then
                local y = kp.value + kp.handleInY
                if y < lo then
                    lo = y
                end
                if y > hi then
                    hi = y
                end
            end
            if kp.handleOutY then
                local y = kp.value + kp.handleOutY
                if y < lo then
                    lo = y
                end
                if y > hi then
                    hi = y
                end
            end
        end
    end
    local rawLo, rawHi = lo, hi
    -- 5% padding around data, with a 0.1 floor so flat-line graphs don't end up
    -- zero-tall.
    local pad = (hi - lo) * 0.05
    if pad < 0.1 then
        pad = 0.1
    end
    lo = math.floor((lo - pad) * 100) / 100
    hi = math.ceil((hi + pad) * 100) / 100
    -- Padding does not push data already inside 0..1 out of it.
    if rawLo >= 0 then
        lo = math.max(lo, 0)
    end
    if rawHi <= 1 then
        hi = math.min(hi, 1)
    end
    if forceUnit then
        return math.min(lo, 0), math.max(hi, 1)
    end
    return lo, hi
end

function U.fmtVal(v)
    if v == 0 then
        return "0"
    end
    local abs = math.abs(v)
    if abs >= 100 then
        return string.format("%.0f", v)
    elseif abs >= 10 then
        return string.format("%.1f", v)
    elseif abs >= 1 then
        return string.format("%.2f", v)
    elseif abs >= 0.1 then
        return string.format("%.3f", v)
    else
        return string.format("%.4g", v)
    end
end

-- Line clipping (Cohen-Sutherland).

local CLIP_LEFT, CLIP_RIGHT, CLIP_BOTTOM, CLIP_TOP = 1, 2, 4, 8

local function clipOutcode(x, y, lo, hi)
    local code = 0
    if x < lo then
        code = code + CLIP_LEFT
    elseif x > hi then
        code = code + CLIP_RIGHT
    end
    if y < lo then
        code = code + CLIP_TOP
    elseif y > hi then
        code = code + CLIP_BOTTOM
    end
    return code
end

function U.clipLine(nx1, ny1, nx2, ny2)
    local LO = -C.LINE_CLAMP_MARGIN
    local HI = 1 + C.LINE_CLAMP_MARGIN
    local c1 = clipOutcode(nx1, ny1, LO, HI)
    local c2 = clipOutcode(nx2, ny2, LO, HI)
    for _ = 1, 20 do
        if bit32.band(c1, c2) ~= 0 then
            return nil
        end
        if c1 == 0 and c2 == 0 then
            return nx1, ny1, nx2, ny2
        end
        local co = c1 ~= 0 and c1 or c2
        local dx, dy = nx2 - nx1, ny2 - ny1
        local x, y
        if bit32.band(co, CLIP_BOTTOM) ~= 0 then
            x = nx1 + dx * (HI - ny1) / dy
            y = HI
        elseif bit32.band(co, CLIP_TOP) ~= 0 then
            x = nx1 + dx * (LO - ny1) / dy
            y = LO
        elseif bit32.band(co, CLIP_RIGHT) ~= 0 then
            y = ny1 + dy * (HI - nx1) / dx
            x = HI
        else
            y = ny1 + dy * (LO - nx1) / dx
            x = LO
        end
        if co == c1 then
            nx1 = x
            ny1 = y
            c1 = clipOutcode(nx1, ny1, LO, HI)
        else
            nx2 = x
            ny2 = y
            c2 = clipOutcode(nx2, ny2, LO, HI)
        end
    end
    return nil
end

-- Instance pools.

function U.createPool()
    return { available = {}, inUse = {} }
end

function U.poolAcquire(pool, parent)
    local inst
    local avail = pool.available
    if #avail > 0 then
        inst = avail[#avail]
        avail[#avail] = nil
        inst.Visible = true
        inst.Parent = parent
    else
        inst = Instance.new("Frame")
        inst.BorderSizePixel = 0
        inst.Parent = parent
    end
    table.insert(pool.inUse, inst)
    return inst
end

function U.poolAcquireLabel(pool, parent)
    local inst
    local avail = pool.available
    if #avail > 0 then
        inst = avail[#avail]
        avail[#avail] = nil
        inst.Visible = true
        inst.Parent = parent
    else
        inst = Instance.new("TextLabel")
        inst.BorderSizePixel = 0
        inst.BackgroundTransparency = 1
        -- Grid labels keep the size the renderer gives them: carrying a text role stops
        -- the UI's text adoption (UIBuilder/TypeScale.adopt) from enlarging them on every
        -- reuse.
        inst:SetAttribute("_typeRole", "Caption")
        inst.Parent = parent
    end
    table.insert(pool.inUse, inst)
    return inst
end

function U.poolReleaseAll(pool)
    local inUse = pool.inUse
    local avail = pool.available
    for i = #inUse, 1, -1 do
        local inst = inUse[i]
        inst.Visible = false
        inst.Parent = nil
        table.insert(avail, inst)
        inUse[i] = nil
    end
end

-- Viewport transform: X is 0..1, Y is rangeMin..rangeMax.

function U.viewDefaults()
    return {}
end

function U.dataToNorm(view, time, value, rangeMin, rangeMax)
    local dataRange = math.max(0.001, rangeMax - rangeMin)
    local nx = time
    local ny = 1 - (value - rangeMin) / dataRange
    return nx, ny
end

function U.normToData(view, nx, ny, rangeMin, rangeMax)
    local dataRange = math.max(0.001, rangeMax - rangeMin)
    local time = nx
    local value = rangeMin + (1 - ny) * dataRange
    return time, value
end

function U.viewFitAll(view)
    -- No-op: the range lives in rangeMin / rangeMax.
end

function U.viewClamp(view)
    -- No-op.
end

-- Drawing primitives (pooled).

function U.setupDot(f, nx, ny, sizePx, color, zIdx)
    f.Name = "D"
    f.BackgroundColor3 = color
    f.BackgroundTransparency = 0
    f.AnchorPoint = Vector2.new(0.5, 0.5)
    f.Size = UDim2.new(0, sizePx, 0, sizePx)
    f.Position = UDim2.new(nx, 0, ny, 0)
    f.ZIndex = zIdx or 5
    f.Rotation = 0
    local corner = f:FindFirstChildOfClass("UICorner")
    if not corner then
        corner = Instance.new("UICorner", f)
    end
    corner.CornerRadius = UDim.new(0, math.ceil(sizePx / 2))
    local stroke = f:FindFirstChildOfClass("UIStroke")
    if stroke then
        stroke:Destroy()
    end
end

function U.setupBar(f, nx, ny, widthPx, heightPx, color, alpha, zIdx)
    f.Name = "Bar"
    f.BackgroundColor3 = color
    f.BackgroundTransparency = alpha or 0
    f.AnchorPoint = Vector2.new(0.5, 0.5)
    f.Size = UDim2.new(0, widthPx, 0, heightPx)
    f.Position = UDim2.new(nx, 0, ny, 0)
    f.ZIndex = zIdx or 5
    f.Rotation = 0
    local corner = f:FindFirstChildOfClass("UICorner")
    if corner then
        corner:Destroy()
    end
    local stroke = f:FindFirstChildOfClass("UIStroke")
    if stroke then
        stroke:Destroy()
    end
end

function U.setupRing(f, nx, ny, sizePx, color, strokeThick, alpha, zIdx)
    f.Name = "Ring"
    f.BackgroundTransparency = 1
    f.AnchorPoint = Vector2.new(0.5, 0.5)
    f.Size = UDim2.new(0, sizePx, 0, sizePx)
    f.Position = UDim2.new(nx, 0, ny, 0)
    f.ZIndex = zIdx or 5
    f.Rotation = 0
    local corner = f:FindFirstChildOfClass("UICorner")
    if not corner then
        corner = Instance.new("UICorner", f)
    end
    corner.CornerRadius = UDim.new(0, math.ceil(sizePx / 2))
    local stroke = f:FindFirstChildOfClass("UIStroke")
    if not stroke then
        stroke = Instance.new("UIStroke", f)
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    end
    stroke.Color = color
    stroke.Transparency = alpha or 0
    stroke.Thickness = strokeThick or 1.5
end

-- A segment as a rotated thin Frame: the screen length is divided by uiScale for
-- Position.Offset, and +1 on Size leaves no gap where segments meet.
function U.setupLine(f, nx1, ny1, nx2, ny2, color, thick, alpha, absW, absH, uiScale)
    local midNx, midNy = (nx1 + nx2) / 2, (ny1 + ny2) / 2
    local dx = (nx2 - nx1) * absW
    local dy = (ny2 - ny1) * absH
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 0.1 then
        f.Visible = false
        return false
    end
    f.Name = "L"
    f.BackgroundColor3 = color
    f.BackgroundTransparency = alpha or 0
    f.AnchorPoint = Vector2.new(0.5, 0.5)
    f.Size = UDim2.new(0, math.ceil(len / uiScale) + 1, 0, thick or 1)
    f.Position = UDim2.new(midNx, 0, midNy, 0)
    f.Rotation = math.deg(math.atan2(dy, dx))
    f.ZIndex = 2
    local corner = f:FindFirstChildOfClass("UICorner")
    if corner then
        corner:Destroy()
    end
    local stroke = f:FindFirstChildOfClass("UIStroke")
    if stroke then
        stroke:Destroy()
    end
    return true
end

function U.setupStrip(f, posX, posY, sizeX, sizeY, color, alpha, zIdx)
    f.Name = "E"
    f.BackgroundColor3 = color
    f.BackgroundTransparency = alpha or 0.82
    f.AnchorPoint = Vector2.new(0, 0)
    f.Position = UDim2.new(posX, 0, posY, 0)
    f.Size = UDim2.new(sizeX, 0, sizeY, 0)
    f.ZIndex = zIdx or 1
    f.Rotation = 0
    local corner = f:FindFirstChildOfClass("UICorner")
    if corner then
        corner:Destroy()
    end
    local stroke = f:FindFirstChildOfClass("UIStroke")
    if stroke then
        stroke:Destroy()
    end
end

-- drawLine without a pool, for static UI (preset thumbnails).
function U.drawLineStatic(parent, nx1, ny1, nx2, ny2, color, thick, alpha, absW, absH, uiScale)
    local midNx, midNy = (nx1 + nx2) / 2, (ny1 + ny2) / 2
    local dx = (nx2 - nx1) * absW
    local dy = (ny2 - ny1) * absH
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 0.1 then
        return nil
    end
    local f = Instance.new("Frame")
    f.Name = "L"
    f.BackgroundColor3 = color
    f.BackgroundTransparency = alpha or 0
    f.BorderSizePixel = 0
    f.AnchorPoint = Vector2.new(0.5, 0.5)
    f.Size = UDim2.new(0, math.ceil(len / (uiScale or 1)) + 1, 0, thick or 1)
    f.Position = UDim2.new(midNx, 0, midNy, 0)
    f.Rotation = math.deg(math.atan2(dy, dx))
    f.ZIndex = 2
    f.Parent = parent
    return f
end

-- UI helpers.

function U.ac(p, r)
    Instance.new("UICorner", p).CornerRadius = r or UDim.new(0, 5)
end

function U.addStroke(p, T)
    local s = Instance.new("UIStroke", p)
    s.Color = T.Border
    s.Transparency = T.BorderAlpha
    s.Thickness = 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    return s
end

function U.blob(n, par, sz, T)
    local f = Instance.new("Frame")
    f.Name = n
    f.BackgroundColor3 = T.BlobBg
    f.BackgroundTransparency = T.BlobAlpha
    f.BorderSizePixel = 0
    f.Size = sz or UDim2.new(1, 0, 0, 24)
    if par then
        f.Parent = par
    end
    U.ac(f)
    local stroke = U.addStroke(f, T)
    return f, stroke
end

-- A region of the Classic view's panel `height` tall and as wide as the panel inside its
-- side margins: a boxed blob, tracked for theme refresh.
function U.region(L, name, panel, height, T, trackBlob, trackStroke)
    local size = UDim2.new(1, -L.side * 2, 0, height)
    local frame, stroke = U.blob(name, panel, size, T)
    trackBlob(frame)
    trackStroke(stroke)
    return frame
end

function U.btn(n, par, txt, sz, T, col)
    local b = Instance.new("TextButton")
    b.Name = n
    b.BackgroundColor3 = T.BlobBg
    b.BackgroundTransparency = T.BlobAlpha
    b.Text = txt
    b.TextColor3 = col or T.Gold
    b.Font = T.Font
    b.TextSize = 10
    b.Size = sz or UDim2.new(0, 50, 0, 22)
    b.BorderSizePixel = 0
    b.AutoButtonColor = true
    if par then
        b.Parent = par
    end
    U.ac(b)
    local stroke = U.addStroke(b, T)
    return b, stroke
end

function U.inp(par, def, T, w)
    local f, fStroke = U.blob("IW", par, UDim2.new(0, w or 48, 1, -2), T)
    local tb = Instance.new("TextBox")
    tb.Name = "In"
    tb.BackgroundTransparency = 1
    tb.Text = def or "0"
    tb.TextColor3 = T.BrightGold
    tb.Font = T.Font
    tb.TextSize = 9
    tb.TextXAlignment = Enum.TextXAlignment.Center
    tb.ClearTextOnFocus = false
    tb.Size = UDim2.new(1, -6, 1, 0)
    tb.Position = UDim2.new(0, 3, 0, 0)
    tb.BorderSizePixel = 0
    tb.Parent = f
    return tb, f, fStroke
end

function U.lbl(par, txt, T, w)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Text = txt
    l.TextColor3 = T.DarkGold
    l.Font = T.Font
    l.TextSize = 8
    l.TextXAlignment = Enum.TextXAlignment.Right
    l.Size = UDim2.new(0, w or 14, 1, 0)
    l.BorderSizePixel = 0
    l.Parent = par
    return l
end

return U
