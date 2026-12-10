--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    BezierConverter: turns a Forge BezierParticle Attachment into a Part-Icles Part emitter.

    Source layout:
      Attachment  BezierParticle tag; Duration, Speed_*, Easing_Curve, ShapeFace, MinInitRot, RotSpeed_*, EmitCount ...
        Part      the visual (refObj)
        Points    numbered anchor Attachments with optional T0 / T1 handles
        End       optional Attachment that replaces the last anchor

    The Part is cloned at the attachment's WorldCFrame and transformed as a Part. The path is baked
    into PosOffsetX/Y/Z graphs in attachment-local space with Speed 0; FacePath adds RotSpeed graphs
    that turn the particle along the tangent. ShapeFace Inward and InAndOut become InvertMotion.
    EmitOnFinish / EmitOnImpact folders become emit targets on OnDeath / OnHit.

    API:
      convert(ctx, sourceAttachment, report)   replaces the attachment with the emitter
      buildPointsLocal(attachment, ignoreEnd)  control points in the attachment's local space, or nil
]]

local Helpers = require(script.Parent.Helpers)
local CurveSampling = require(script.Parent.CurveSampling)

local BezierConverter = {}

local SAMPLES = 16

-- Control points for CurveSampling.evalBezier3D, per segment {anchor, T0, next T1, next
-- anchor}, in the attachment's local space so the curve moves with the output. An `End`
-- child replaces the last anchor (End/T1 its handle); `ignoreEnd` skips that
-- (LightningConverter places End in world space).
local function _buildBezierPointsLocal(refAttachment, ignoreEnd)
    local root = refAttachment:FindFirstChild("Points")
    if not root or not root:IsA("Attachment") then
        return nil
    end
    local children = root:GetChildren()
    table.sort(children, function(a, b)
        local an, bn = tonumber(a.Name), tonumber(b.Name)
        if an and bn then
            return an < bn
        end
        return tostring(a.Name) < tostring(b.Name)
    end)
    local anchors = {}
    for _, ch in ipairs(children) do
        if ch:IsA("Attachment") then
            anchors[#anchors + 1] = ch
        end
    end
    if #anchors < 2 then
        return nil
    end

    -- Handles add through their anchor's CFrame. WorldCFrame is not used: it folds in the
    -- parent part's rotation and distorts the stored graph values. Assumes Points.CFrame
    -- is identity.
    local function _toLocal(att)
        if att.Parent == root then
            return att.CFrame.Position
        end
        local anchor = att.Parent
        return anchor.CFrame * att.CFrame.Position
    end

    local endAtt = (not ignoreEnd) and refAttachment:FindFirstChild("End") or nil
    if endAtt and not endAtt:IsA("Attachment") then
        endAtt = nil
    end
    local endT1 = endAtt and endAtt:FindFirstChild("T1")
    if endT1 and not endT1:IsA("Attachment") then
        endT1 = nil
    end

    local pts = {}
    for i, p in ipairs(anchors) do
        local t0 = p:FindFirstChild("T0")
        local t1 = p:FindFirstChild("T1")
        if i == 1 then
            pts[#pts + 1] = _toLocal(p)
        end
        if i ~= 1 then
            pts[#pts + 1] = (t1 and t1:IsA("Attachment")) and _toLocal(t1) or _toLocal(p)
        end
        if i ~= 1 and i ~= #anchors then
            pts[#pts + 1] = _toLocal(p)
        end
        if i ~= #anchors then
            pts[#pts + 1] = (t0 and t0:IsA("Attachment")) and _toLocal(t0) or _toLocal(p)
        end
        if i == #anchors then
            pts[#pts + 1] = _toLocal(p)
        end
    end

    if endAtt and #pts >= 4 then
        pts[#pts] = _toLocal(endAtt)
        pts[#pts - 1] = (endT1 and _toLocal(endT1)) or _toLocal(endAtt)
    end
    return pts
end
BezierConverter.buildPointsLocal = _buildBezierPointsLocal

local _SHAPE_MAP = {
    Box = "Box",
    Cylinder = "Cylinder",
    Sphere = "Sphere",
    Disc = "Disc"
}

-- Writes the spawn shape, SpreadAngle and EmissionDirection. Forge spreads spawns over a
-- shape only when the attachment's parent is a BasePart; defaults match Forge's (Box,
-- Volume, partial 1, Top).
local function _applyShape(TR, clone, sourceAttachment)
    -- init.luau wraps a directly selected attachment in a Model; _OrigForgeParent keeps
    -- the real parent.
    local origParentRef = sourceAttachment:FindFirstChild("_OrigForgeParent")
    local parent
    if origParentRef and origParentRef:IsA("ObjectValue") and origParentRef.Value then
        parent = origParentRef.Value
    else
        parent = sourceAttachment.Parent
    end
    -- Any BasePart parent, however small: a tiny sphere still gives each particle its own
    -- direction.
    local hasMeaningfulSize = parent and parent:IsA("BasePart")
    if hasMeaningfulSize then
        local shapeName = Helpers.attr(sourceAttachment, "Shape", "Box")
        local mapped = _SHAPE_MAP[shapeName] or "Box"
        local partial = Helpers.attr(sourceAttachment, "ShapePartial", 1)
        if typeof(partial) ~= "number" then
            partial = 1
        end
        partial = math.clamp(partial, 0, 1)
        local style = Helpers.attr(sourceAttachment, "ShapeStyle", "Volume")
        -- ShapeInOut flips the spawn direction, which LookAtInitially folds into the
        -- spawn rotation.
        local face = Helpers.attr(sourceAttachment, "ShapeFace", "Outward")
        local mappedFace = "Outward"
        if face == "Inward" then
            mappedFace = "Inward"
        elseif face == "InAndOut" then
            mappedFace = "InAndOut"
        end
        TR.write(clone, "UseShape", true)
        TR.write(clone, "Shape", mapped)
        TR.write(clone, "ShapePartial", partial)
        TR.write(clone, "ShapeInOut", mappedFace)
        -- Each particle takes its shape direction as spawn rotation, so DisplacementMode
        -- Local turns the baked path per particle; without it every particle traces the
        -- same path.
        TR.write(clone, "LookAtInitially", true)

        -- Hidden proxy of the parent: Forge spawns over the parent's Size, not the small
        -- visual.
        local proxy = Instance.new("Part")
        proxy.Name = "_ShapeExtents"
        proxy.Anchored = true
        proxy.CanCollide = false
        proxy.CanQuery = false
        proxy.CanTouch = false
        proxy.Transparency = 1
        proxy.Size = parent.Size
        proxy.CFrame = parent.CFrame
        proxy.Parent = clone
        local link = clone:FindFirstChild("ShapePart")
        if not link then
            link = Instance.new("ObjectValue")
            link.Name = "ShapePart"
            link.Parent = clone
        end
        link.Value = proxy

        -- Forge's partial 1 is the full surface or full volume by style; Roblox's
        -- ShapePartial 1 is the surface only and 0 the full volume.
        if style == "Volume" then
            TR.write(clone, "ShapePartial", 0)
        else
            TR.write(clone, "ShapePartial", partial)
        end
    end
    local spread = Helpers.attr(sourceAttachment, "SpreadAngle", Vector3.zero)
    if typeof(spread) == "Vector3" then
        TR.write(clone, "SpreadAngle", Vector2.new(spread.X, spread.Y))
    end
    local emDir = Helpers.attr(sourceAttachment, "EmissionDirection", "Top")
    if typeof(emDir) == "string" then
        local ok, normalId = pcall(function()
            return Enum.NormalId[emDir]
        end)
        if ok and normalId then
            TR.write(clone, "EmissionDirection", normalId.Name)
        end
    end
end

-- FacePath: the path is baked into PosOffset graphs (20 samples, linear between them) and
-- RotSpeed graphs (OverLife) turn the LookVector along the tangent so trails follow it.
-- Integrating Speed along an Euler-interpolated direction drifts 20-30% off sharp curves;
-- the chords stay within 10%.
local function _writeFacePathVelocityVectored(TR, clone, points, easingCurve, warpFn, teff, sourceAttachment)
    local SAMPLES = 20
    local positions, tangents = CurveSampling.sample3DBezier(points, SAMPLES, easingCurve, warpFn, false)
    local n = SAMPLES

    -- Deltas in attachment-local space; DisplacementMode Local turns them by the spawn
    -- rotation.
    local origin = positions[1]
    local posXKp = table.create(n)
    local posYKp = table.create(n)
    local posZKp = table.create(n)
    for i = 1, n do
        local t = (i - 1) / (n - 1)
        local delta = positions[i] - origin
        posXKp[i] = NumberSequenceKeypoint.new(t, delta.X)
        posYKp[i] = NumberSequenceKeypoint.new(t, delta.Y)
        posZKp[i] = NumberSequenceKeypoint.new(t, delta.Z)
    end
    TR.write(clone, "PosOffsetX", NumberSequence.new(posXKp))
    TR.write(clone, "PosOffsetY", NumberSequence.new(posYKp))
    TR.write(clone, "PosOffsetZ", NumberSequence.new(posZKp))

    -- Position comes from the PosOffset graphs alone.
    TR.write(clone, "Speed", Helpers.seq2(0, 0))
    TR.write(clone, "VelocityVectored", false)
    TR.write(clone, "DirMode", "Local")
    TR.write(clone, "DisplacementMode", "Local")

    -- Tangent orientation per keypoint as YXZ Eulers; RotOrder Global composes ry * rx *
    -- rz back into it.
    local rxArr = table.create(n)
    local ryArr = table.create(n)
    local rzArr = table.create(n)
    for i = 1, n do
        local orient = CurveSampling.orientFromTangent_LookAt(tangents[i])
        local rx, ry, rz = orient:ToEulerAnglesYXZ()
        rxArr[i], ryArr[i], rzArr[i] = rx, ry, rz
    end
    CurveSampling.unwrapAngles(rxArr)
    CurveSampling.unwrapAngles(ryArr)
    CurveSampling.unwrapAngles(rzArr)

    -- Forge's tumble, rs*t + (re-rs)*t^2/2 scaled by teff, is added to the tangent
    -- angles.
    local minRot = sourceAttachment:GetAttribute("MinInitRot") or Vector3.zero
    local maxRot = sourceAttachment:GetAttribute("MaxInitRot") or Vector3.zero
    if typeof(minRot) ~= "Vector3" then
        minRot = Vector3.zero
    end
    if typeof(maxRot) ~= "Vector3" then
        maxRot = Vector3.zero
    end
    local function _sign(a, b)
        local m = (a + b) * 0.5
        return m > 0 and 1 or (m < 0 and -1 or 0)
    end
    local signX = _sign(minRot.X, maxRot.X)
    local signY = _sign(minRot.Y, maxRot.Y)
    local signZ = _sign(minRot.Z, maxRot.Z)
    local rsRange = Helpers.range(sourceAttachment, "RotSpeed_Start", 0, 0)
    local reRange = Helpers.range(sourceAttachment, "RotSpeed_End", 0, 0)
    local rsMid = (rsRange.Min + rsRange.Max) * 0.5
    local rsEnv = (rsRange.Max - rsRange.Min) * 0.5
    local reMid = (reRange.Min + reRange.Max) * 0.5
    local reEnv = (reRange.Max - reRange.Min) * 0.5
    local function _tumbleDeg(t, rs, re)
        return teff * (rs * t + (re - rs) * t * t / 2)
    end

    local rotXKp = table.create(n)
    local rotYKp = table.create(n)
    local rotZKp = table.create(n)
    for i = 1, n do
        local t = (i - 1) / (n - 1)
        local tumbleMid = _tumbleDeg(t, rsMid, reMid)
        local tumbleEnv = math.abs(_tumbleDeg(t, rsEnv, reEnv))
        local function _kp(tangentDeg, sign)
            return NumberSequenceKeypoint.new(t, tangentDeg + sign * tumbleMid, sign ~= 0 and tumbleEnv or 0)
        end
        rotXKp[i] = _kp(math.deg(rxArr[i]), signX)
        rotYKp[i] = _kp(math.deg(ryArr[i]), signY)
        rotZKp[i] = _kp(math.deg(rzArr[i]), signZ)
    end
    TR.write(clone, "RotSpeedX", NumberSequence.new(rotXKp))
    TR.write(clone, "RotSpeedY", NumberSequence.new(rotYKp))
    TR.write(clone, "RotSpeedZ", NumberSequence.new(rotZKp))
    TR.write(clone, "RotMode", "OverLife")
    TR.write(clone, "RotOrder", "Global")

    -- MinInitRot / MaxInitRot become per-emit rotation ranges; SpreadAngle stays the
    -- native attribute.
    local function _writeRotAxis(axis, axisMin, axisMax)
        if axisMin ~= 0 or axisMax ~= 0 then
            TR.write(clone, "Rot" .. axis, NumberRange.new(axisMin, axisMax))
        end
    end
    _writeRotAxis("X", minRot.X, maxRot.X)
    _writeRotAxis("Y", minRot.Y, maxRot.Y)
    _writeRotAxis("Z", minRot.Z, maxRot.Z)
end

-- End override: Forge ends every path at End. One shared graph cannot converge per
-- particle, so the path is baked as (sample - start) + surfaceOffset * (1 - t) with
-- random RotX/Y/Z: particles start on a sphere of radius |surfaceOffset| and follow the
-- bezier's shape inward.
local _EMISSION_AXIS = {
    Top = Vector3.new(0, 1, 0),
    Bottom = Vector3.new(0, -1, 0),
    Front = Vector3.new(0, 0, -1),
    Back = Vector3.new(0, 0, 1),
    Left = Vector3.new(-1, 0, 0),
    Right = Vector3.new(1, 0, 0)
}
local function _writeConvergePath(TR, clone, sourceAttachment, points, easingCurve, warpFn, arcSpace, parent)
    -- Radius is half the parent's Size magnitude: one scalar, as one graph cannot follow
    -- Forge's per-axis ellipsoid.
    local hasBasePartParent = parent and parent:IsA("BasePart")
    local emDir = Helpers.attr(sourceAttachment, "EmissionDirection", "Top")
    local surfaceDir = _EMISSION_AXIS[emDir] or _EMISSION_AXIS.Top
    local radius = 0
    if hasBasePartParent then
        radius = math.max(parent.Size.Magnitude * 0.5, 1)
    end
    local surfaceOffset = surfaceDir * radius

    local positions = CurveSampling.sample3DBezier(points, 16, easingCurve, warpFn, false)
    local n = #positions
    local startPos = positions[1]

    local posX = table.create(n)
    local posY = table.create(n)
    local posZ = table.create(n)
    for i = 1, n do
        local t = (i - 1) / (n - 1)
        local bezierDelta = positions[i] - startPos
        local surfaceComponent = surfaceOffset * (1 - t)
        local total = bezierDelta + surfaceComponent
        posX[i] = NumberSequenceKeypoint.new(t, total.X)
        posY[i] = NumberSequenceKeypoint.new(t, total.Y)
        posZ[i] = NumberSequenceKeypoint.new(t, total.Z)
    end
    TR.write(clone, "PosOffsetX", NumberSequence.new(posX))
    TR.write(clone, "PosOffsetY", NumberSequence.new(posY))
    TR.write(clone, "PosOffsetZ", NumberSequence.new(posZ))

    -- Without a BasePart parent Forge spawns at a point, so every particle traces the
    -- same path.
    if hasBasePartParent then
        TR.write(clone, "RotX", NumberRange.new(-180, 180))
        TR.write(clone, "RotY", NumberRange.new(-180, 180))
        TR.write(clone, "RotZ", NumberRange.new(-180, 180))
    end

    TR.write(clone, "DirMode", "Local")
    TR.write(clone, "DisplacementMode", "Local")
    TR.write(clone, "Speed", Helpers.seq2(0, 0))
    TR.write(clone, "VelocityVectored", false)
end

-- FacePath off, no End: PosOffset graphs, initial rotation and optional tumble.
local function _writeNonFacePathPosOffset(TR, clone, points, easingCurve, warpFn, arcSpace, sourceAttachment)
    local SAMPLES = 16
    -- Parametric t, as Forge's runtime samples it.
    local positions = CurveSampling.sample3DBezier(points, SAMPLES, easingCurve, warpFn, false)
    local origin = positions[1]
    -- Attachment-local deltas with DisplacementMode Local, so the path turns with the
    -- emitter. World deltas would shrink the graph values and stay fixed when the output
    -- is rotated.
    local posXKp = table.create(SAMPLES)
    local posYKp = table.create(SAMPLES)
    local posZKp = table.create(SAMPLES)
    for i = 1, SAMPLES do
        local t = (i - 1) / (SAMPLES - 1)
        local delta = positions[i] - origin
        posXKp[i] = NumberSequenceKeypoint.new(t, delta.X)
        posYKp[i] = NumberSequenceKeypoint.new(t, delta.Y)
        posZKp[i] = NumberSequenceKeypoint.new(t, delta.Z)
    end
    TR.write(clone, "PosOffsetX", NumberSequence.new(posXKp))
    TR.write(clone, "PosOffsetY", NumberSequence.new(posYKp))
    TR.write(clone, "PosOffsetZ", NumberSequence.new(posZKp))
    TR.write(clone, "DirMode", "Local")
    TR.write(clone, "DisplacementMode", "Local")
    TR.write(clone, "Speed", Helpers.seq2(0, 0))
    TR.write(clone, "VelocityVectored", false)

    -- Initial rotation only: Speed is 0, so SpreadAngle does not move the particle.
    local minRot = sourceAttachment:GetAttribute("MinInitRot") or Vector3.zero
    local maxRot = sourceAttachment:GetAttribute("MaxInitRot") or Vector3.zero
    if typeof(minRot) ~= "Vector3" then
        minRot = Vector3.zero
    end
    if typeof(maxRot) ~= "Vector3" then
        maxRot = Vector3.zero
    end
    if minRot.X ~= 0 or maxRot.X ~= 0 then
        TR.write(clone, "RotX", NumberRange.new(minRot.X, maxRot.X))
    end
    if minRot.Y ~= 0 or maxRot.Y ~= 0 then
        TR.write(clone, "RotY", NumberRange.new(minRot.Y, maxRot.Y))
    end
    if minRot.Z ~= 0 or maxRot.Z ~= 0 then
        TR.write(clone, "RotZ", NumberRange.new(minRot.Z, maxRot.Z))
    end

    local rsRange = Helpers.range(sourceAttachment, "RotSpeed_Start", 0, 0)
    local reRange = Helpers.range(sourceAttachment, "RotSpeed_End", 0, 0)
    if rsRange.Max ~= 0 or reRange.Max ~= 0 then
        TR.write(clone, "RotMode", "Speed")
        local rsMid, rsEnv = (rsRange.Min + rsRange.Max) * 0.5, (rsRange.Max - rsRange.Min) * 0.5
        local reMid, reEnv = (reRange.Min + reRange.Max) * 0.5, (reRange.Max - reRange.Min) * 0.5
        local seq = NumberSequence.new({
            NumberSequenceKeypoint.new(0, rsMid, rsEnv),
            NumberSequenceKeypoint.new(1, reMid, reEnv)
        })
        TR.write(clone, "RotSpeedX", seq)
        TR.write(clone, "RotSpeedY", seq)
        TR.write(clone, "RotSpeedZ", seq)
    end
end

-- Replaces the Attachment, which cannot host an emitter Part, with a transformed clone of
-- its Part.
function BezierConverter.convert(ctx, sourceAttachment, report)
    if not sourceAttachment:IsA("Attachment") then
        report.warnings[#report.warnings + 1] = "Bezier source '"
            .. sourceAttachment:GetFullName()
            .. "' is not an Attachment; skipped."
        report.skippedCount += 1
        return
    end

    local refPart = sourceAttachment:FindFirstChildOfClass("Part")
    if not refPart then
        report.warnings[#report.warnings + 1] = "Bezier '"
            .. sourceAttachment.Name
            .. "' has no Part child (refObj); skipped."
        report.skippedCount += 1
        return
    end

    local container = sourceAttachment.Parent or workspace

    local points = _buildBezierPointsLocal(sourceAttachment)
    if not points or #points < 4 then
        report.warnings[#report.warnings + 1] = "Bezier '"
            .. sourceAttachment.Name
            .. "' has insufficient Points (need >= 2 anchors); skipped."
        report.skippedCount += 1
        return
    end

    -- Effect children are detached before Transform (its RenderTemplate strip would
    -- destroy them) and put back inside the RenderTemplate after.
    local clone = refPart:Clone()
    clone.Name = sourceAttachment.Name
    clone.Anchored = true
    clone.CanCollide = false
    clone.CanQuery = false
    clone.CanTouch = false
    -- Bezier-local points then map directly to spawn-local PosOffset values.
    clone.CFrame = sourceAttachment.WorldCFrame

    local survivors = {}
    for _, child in ipairs(clone:GetChildren()) do
        if
            child:IsA("ParticleEmitter")
            or child:IsA("Trail")
            or child:IsA("Sound")
            or child:IsA("BasePart")
            or child:IsA("Model")
            or child:IsA("Light")
            or child:IsA("Highlight")
            or child:IsA("Attachment")
            or child:IsA("Beam")
        then
            survivors[#survivors + 1] = child
            child.Parent = nil
        end
    end

    -- Stale Part-Icles markers would make Transform skip the clone.
    Helpers.clearPartIclesMarkers(clone)
    -- The maths reads the untouched source, so the clone drops every Forge attribute and
    -- tag.
    Helpers.stripAllForge(clone)
    clone.Parent = container

    local ok, err = pcall(function()
        ctx.Part:Transform(clone)
    end)
    if not ok then
        report.warnings[#report.warnings + 1] =
            string.format("Transform errored on bezier '%s': %s", sourceAttachment.Name, tostring(err))
        report.skippedCount += 1
        clone:Destroy()
        return
    end
    local rt = clone:FindFirstChild("RenderTemplate")
    if rt then
        for _, p in ipairs(survivors) do
            -- Keeps the nested-emit attributes, as EffectConverters.convertMesh does.
            Helpers.stripPreservingNestedEmit(p)
            p.Parent = rt
        end
    end

    -- Drop children a Part-Icles Part does not use (same list as convertMesh).
    -- EmitOnFinish / EmitOnImpact live on the source attachment and are converted below.
    local _KEEP = {
        PartIcleProperties = true,
        RenderTemplate = true,
        EmitParent = true,
        Link = true,
        AccelTarget = true,
        Dir = true,
        ShapePart = true,
        MeshFlipbooks = true,
        MeshFrames = true,
        BeamFlipbooks = true,
        ImageFlipbooks = true,
        GraphBlender = true
    }
    for _, child in ipairs(clone:GetChildren()) do
        if not _KEEP[child.Name] then
            child:Destroy()
        end
    end

    -- Speed_Curve warps the sampling and sets the effective lifetime.
    local duration = Helpers.range(sourceAttachment, "Duration", 1, 1)
    local meanDuration = (duration.Min + duration.Max) * 0.5
    if meanDuration <= 0 then
        meanDuration = 1
    end
    local speedStart = Helpers.attr(sourceAttachment, "Speed_Start", 1)
    local speedEnd = Helpers.attr(sourceAttachment, "Speed_End", 1)
    local speedCurve = sourceAttachment:GetAttribute("Speed_Curve")
    local speedDuration = Helpers.attr(sourceAttachment, "Speed_Duration", 0.1)
    local warpFn, teff = CurveSampling.buildSpeedWarp(speedStart, speedEnd, speedCurve, speedDuration, meanDuration)

    local easingCurve = sourceAttachment:GetAttribute("Easing_Curve")
    local arcSpace = Helpers.attr(sourceAttachment, "ArcSpace", false)

    local TR = ctx.TypeRegistry
    TR.write(clone, "Lifetime", NumberRange.new(teff, teff))

    local endAtt = sourceAttachment:FindFirstChild("End")
    if endAtt and not endAtt:IsA("Attachment") then
        endAtt = nil
    end
    local hasEndOverride = endAtt ~= nil

    -- FacePath: baked path plus tangent rotation. Otherwise the converge path when End
    -- exists, else the baked path.
    local facePath = Helpers.attr(sourceAttachment, "FacePath", false)
    if facePath then
        _writeFacePathVelocityVectored(TR, clone, points, easingCurve, warpFn, teff, sourceAttachment)
        if hasEndOverride then
            report.warnings[#report.warnings + 1] = string.format(
                "Bezier '%s'  -  FacePath=true with End override: per-particle convergence not reproducible via shared baseDir graph; particles follow shared path, not End-pinned trajectories.",
                sourceAttachment.Name
            )
        end
    elseif hasEndOverride then
        -- The real parent, as in _applyShape.
        local origParentRef = sourceAttachment:FindFirstChild("_OrigForgeParent")
        local resolvedParent = sourceAttachment.Parent
        if origParentRef and origParentRef:IsA("ObjectValue") and origParentRef.Value then
            resolvedParent = origParentRef.Value
        end
        _writeConvergePath(TR, clone, sourceAttachment, points, easingCurve, warpFn, arcSpace, resolvedParent)
    else
        _writeNonFacePathPosOffset(TR, clone, points, easingCurve, warpFn, arcSpace, sourceAttachment)
    end

    -- The converge path spreads its own spawns, so it skips the shape.
    if not hasEndOverride then
        _applyShape(TR, clone, sourceAttachment)
    end
    if facePath then
        TR.write(clone, "EmissionDirection", "Front")
    end

    -- Inward plays the path backward; InAndOut keeps only the inward half.
    local face = Helpers.attr(sourceAttachment, "ShapeFace", "Outward")
    local mirrorPaths = Helpers.attr(sourceAttachment, "MirrorPaths", true) == true
    if face == "Inward" or face == "InAndOut" then
        TR.write(clone, "InvertMotion", true)
        if face == "InAndOut" then
            report.warnings[#report.warnings + 1] = string.format(
                "Bezier '%s'  -  ShapeFace=InAndOut collapsed to Inward only (single-emitter limit).",
                sourceAttachment.Name
            )
        end
    end

    local rate = sourceAttachment:GetAttribute("Rate")
    if typeof(rate) == "number" and rate > 0 then
        TR.write(clone, "Rate", rate)
    end

    -- Forge's duration mode emits by rate only, so EmitDuration > 0 drops the EmitCount
    -- burst.
    local emitCount = Helpers.attr(sourceAttachment, "EmitCount", 1)
    local emitDuration = Helpers.attr(sourceAttachment, "EmitDuration", 0)
    if emitDuration > 0 then
        emitCount = 0
    end
    clone:SetAttribute("EmitCount", emitCount)
    clone:SetAttribute("EmitDelay", Helpers.attr(sourceAttachment, "EmitDelay", 0))
    clone:SetAttribute("EmitDuration", emitDuration)

    -- Forge DestroyDelay (linger after the last particle) maps to PartLife.
    local destroyDelay = Helpers.attr(sourceAttachment, "DestroyDelay", 0)
    if typeof(destroyDelay) == "number" and destroyDelay > 0 then
        TR.write(clone, "PartLife", destroyDelay)
    end

    -- EmitOnFinish fires at the path's end (OnDeath), EmitOnImpact on collision (OnHit).
    local bezierLabel = "Bezier '" .. sourceAttachment.Name .. "'"
    Helpers.wireEmitTarget(
        ctx,
        clone,
        sourceAttachment,
        report,
        "EmitOnFinish",
        "OnDeath",
        "_OnDeath_EmitTargets",
        bezierLabel
    )
    Helpers.wireEmitTarget(
        ctx,
        clone,
        sourceAttachment,
        report,
        "EmitOnImpact",
        "OnHit",
        "_OnHit_EmitTargets",
        bezierLabel
    )

    -- Forge mirrors only with an End, for about half the particles; RotZ from 0 to the
    -- mirror angle spreads between the two.
    if mirrorPaths and hasEndOverride then
        local mirrorRot = Helpers.attr(sourceAttachment, "MirrorRotation", Vector3.new(0, 0, 180))
        if typeof(mirrorRot) ~= "Vector3" then
            mirrorRot = Vector3.new(0, 0, 180)
        end
        if math.abs(mirrorRot.Z) > 1e-3 then
            TR.write(clone, "RotZ", NumberRange.new(0, mirrorRot.Z))
        end
    end

    report.successCount += 1
    report.mappedTypes.bezier = (report.mappedTypes.bezier or 0) + 1

    if sourceAttachment:GetAttribute("ProjectileEnabled") then
        report.warnings[#report.warnings + 1] = string.format(
            "Bezier '%s'  -  ProjectileEnabled (post-path straight-line continuation) not converted; particle stops at path end.",
            sourceAttachment.Name
        )
    end
    if sourceAttachment:GetAttribute("HitboxEnabled") then
        report.warnings[#report.warnings + 1] =
            string.format("Bezier '%s'  -  HitboxEnabled (shapecast collision) not converted.", sourceAttachment.Name)
    end
    if sourceAttachment:GetAttribute("SyncPosition") == true then
        report.warnings[#report.warnings + 1] = string.format(
            "Bezier '%s'  -  SyncPosition (per-frame caster-follow) not auto-Linked; set Link manually if caster needs to drag the path.",
            sourceAttachment.Name
        )
    end

    sourceAttachment:Destroy()
end

return BezierConverter
