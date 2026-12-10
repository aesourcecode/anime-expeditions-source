--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    LightningConverter: turns a Forge LightningBolt (an Attachment tagged "LightningBolt" holding a
    template Part and a `Points` bezier path) into a Part-Icles Lightning emitter.
      path      The chord from Forge's emission frame to the path end. With an `End` attachment
                the bolt runs to a child Attachment at that point (TargetMode Point); without one
                it fires along the chord for its length (Directional). One bend becomes Sag.
      timeline  Lifetime = Duration + DestroyDelay + dissipation. The head sweep becomes
                GrowthSpeed; the Width / Transparency tweens, both fades and the Scale dissipation
                are baked into the Thickness and Transparency graphs (LightningTimeline).
      shape     Segments, Jaggedness x OffsetScale -> Amplitude, RefreshRate -> JitterRate.
      spawn     A BasePart parent scatters bolt starts inside its box (PosX/Y/Z, world axes).
    Not mapped, each reported: a travelling window (Length below 1), projectile flight, the Fill
    highlight, Head / Tail nested effects, speed scaling.

    The emitter replaces the source Attachment under the same parent. Cross-file: `IsLightning` is
    stamped after the attribute strip and before Transform (Modules/Part/Transform reads it).

    API: convert(ctx, sourceAttachment, report)
]]

local Helpers = require(script.Parent.Helpers)
local CurveSampling = require(script.Parent.CurveSampling)
local BezierConverter = require(script.Parent.BezierConverter)
local Timeline = require(script.Parent.LightningTimeline)

local LightningConverter = {}

local PATH_SAMPLES = 24
local MIN_CHORD = 0.05
local MAX_SEGMENTS = 64
-- A bend shallower than this fraction of the chord converts as a straight bolt.
local MIN_SAG = 0.01

local function addWarning(report, sourceAttachment, message)
    report.warnings[#report.warnings + 1] = string.format("Lightning '%s': %s", sourceAttachment.Name, message)
end

local function normalIdOf(value)
    if typeof(value) == "EnumItem" then
        return value
    end
    local ok, item = pcall(function()
        return Enum.NormalId[value]
    end)
    if ok and item then
        return item
    end
    return Enum.NormalId.Top
end

-- The parent Forge reads the origin from. A directly selected attachment sits under a
-- wrapper Model and carries its real parent in the `_OrigForgeParent` sidecar
-- (ForgeConverter/init).
local function originParentOf(sourceAttachment)
    local sidecar = sourceAttachment:FindFirstChild("_OrigForgeParent")
    if sidecar and sidecar:IsA("ObjectValue") and sidecar.Value then
        return sidecar.Value
    end
    return sourceAttachment.Parent
end

-- World CFrame of the lightning attachment, built from intrinsic CFrames so it also holds
-- under the wrapper Model.
local function attachmentWorldCFrame(sourceAttachment, parent)
    if parent and parent:IsA("BasePart") then
        return parent.CFrame * sourceAttachment.CFrame
    end
    if parent and parent:IsA("Attachment") then
        return parent.WorldCFrame * sourceAttachment.CFrame
    end
    return sourceAttachment.WorldCFrame
end

-- Forge's emission frame without the per-bolt randomness: the frame the path is laid out
-- in, at the centre of the parent.
local function emissionFrame(sourceAttachment, parent)
    local normal = Vector3.FromNormalId(normalIdOf(Helpers.attr(sourceAttachment, "EmissionDirection", "Top")))
    local frame
    if parent and parent:IsA("BasePart") then
        local up = math.abs(normal:Dot(Vector3.yAxis)) > 0.99 and Vector3.zAxis or Vector3.yAxis
        frame = parent.CFrame * CFrame.lookAt(Vector3.zero, normal, up)
    else
        local origin = attachmentWorldCFrame(sourceAttachment, parent)
        if parent and parent:IsA("Attachment") then
            origin = parent.WorldCFrame
        end
        frame = origin * CFrame.new(Vector3.zero, normal).Rotation
    end
    if Helpers.attr(sourceAttachment, "ShapeFace", "Outward") == "Inward" then
        frame *= CFrame.fromOrientation(0, math.pi, 0)
    end
    return frame
end

-- World-space samples along the path. Returns (samples, hasEnd) or nil when there is no
-- path.
local function samplePath(sourceAttachment, parent, frame)
    local localPoints = BezierConverter.buildPointsLocal(sourceAttachment, true)
    if not localPoints or #localPoints < 4 then
        return nil
    end

    local worldPoints = table.create(#localPoints)
    for index, point in ipairs(localPoints) do
        worldPoints[index] = frame * (point - localPoints[1])
    end

    local endAttachment = sourceAttachment:FindFirstChild("End")
    local hasEnd = endAttachment ~= nil and endAttachment:IsA("Attachment")
    if hasEnd then
        local attachmentCF = attachmentWorldCFrame(sourceAttachment, parent)
        local endWorld = attachmentCF * endAttachment.CFrame.Position
        local handle = endAttachment:FindFirstChild("T1")
        local handleWorld = endWorld
        if handle and handle:IsA("Attachment") then
            handleWorld = attachmentCF * (endAttachment.CFrame * handle.CFrame.Position)
        end
        worldPoints[#worldPoints] = endWorld
        worldPoints[#worldPoints - 1] = handleWorld
    end

    local samples = CurveSampling.sample3DBezier(worldPoints, PATH_SAMPLES, nil, nil, true)
    return samples, hasEnd
end

-- Chord, arc length and the largest sideways deviation of the sampled path.
local function measurePath(samples)
    local startPos = samples[1]
    local chord = samples[#samples] - startPos
    local chordLength = chord.Magnitude
    if chordLength < MIN_CHORD then
        return nil
    end

    local chordDir = chord.Unit
    local bend = Vector3.zero
    local opposite = 0
    local pathLength = 0
    for index = 2, #samples do
        pathLength += (samples[index] - samples[index - 1]).Magnitude
        local relative = samples[index] - startPos
        local sideways = relative - chordDir * relative:Dot(chordDir)
        if sideways.Magnitude > bend.Magnitude then
            bend = sideways
        end
    end
    if bend.Magnitude > 0 then
        for index = 2, #samples do
            local relative = samples[index] - startPos
            opposite = math.max(opposite, -relative:Dot(bend.Unit))
        end
    end
    return {
        startPos = startPos,
        endPos = samples[#samples],
        chordDir = chordDir,
        chordLength = chordLength,
        pathLength = pathLength,
        bend = bend,
        -- An S-shaped path swings to both sides of the chord; one Sag arc cannot follow
        -- it.
        isSCurve = bend.Magnitude > 0 and opposite > bend.Magnitude * 0.25
    }
end

-- Emitter pose: LookVector along the chord, and the bend pointing along its -Y so Sag
-- (DisplacementMode RigidLocal droops along the emitter's -Y) reproduces the curve.
local function emitterCFrame(path, sag)
    local up
    if sag > 0 then
        up = -path.bend.Unit
    elseif math.abs(path.chordDir:Dot(Vector3.yAxis)) > 0.99 then
        up = Vector3.xAxis
    else
        up = Vector3.yAxis
    end
    return CFrame.lookAt(path.startPos, path.endPos, up)
end

-- Half extents of the parent's box along the world axes (bolt starts scatter inside it).
local function worldHalfExtents(part)
    local half = part.Size / 2
    local cf = part.CFrame
    local right, up, look = cf.RightVector, cf.UpVector, cf.LookVector
    return Vector3.new(
        math.abs(right.X) * half.X + math.abs(up.X) * half.Y + math.abs(look.X) * half.Z,
        math.abs(right.Y) * half.X + math.abs(up.Y) * half.Y + math.abs(look.Y) * half.Z,
        math.abs(right.Z) * half.X + math.abs(up.Z) * half.Y + math.abs(look.Z) * half.Z
    )
end

-- Builds the emitter Part from the template and transforms it. Returns (emitter,
-- survivors).
local function buildEmitter(ctx, sourceAttachment, template, pose, keepChildren)
    local emitter = template:Clone()
    emitter.Name = sourceAttachment.Name
    emitter.Anchored = true
    emitter.CanCollide = false
    emitter.CanQuery = false
    emitter.CanTouch = false
    emitter.CFrame = pose

    -- Transform's RenderTemplate strip destroys bare emitters and lights; they are set
    -- aside and re-parented into the RenderTemplate afterwards. Forge copies the
    -- template's children onto segments only for NestedEffectMode All.
    local survivors = {}
    for _, child in ipairs(emitter:GetChildren()) do
        local isNestedEffect = child:IsA("ParticleEmitter") or child:IsA("Trail") or child:IsA("Light")
        if keepChildren and isNestedEffect then
            table.insert(survivors, child)
            child.Parent = nil
        elseif not keepChildren or child.Name == "EmitOnFinish" then
            child:Destroy()
        end
    end

    -- Own attributes only: kept children carry the emit attributes convertParticle
    -- stamped.
    Helpers.clearPartIclesMarkers(emitter)
    Helpers.stripOwnForge(emitter)
    emitter:SetAttribute("IsLightning", true)
    emitter.Parent = sourceAttachment.Parent or workspace

    local ok, err = pcall(function()
        ctx.Part:Transform(emitter)
    end)
    if not ok or not emitter:GetAttribute("Transformed") then
        emitter:Destroy()
        for _, child in ipairs(survivors) do
            child:Destroy()
        end
        return nil, tostring(err)
    end

    local renderTemplate = emitter:FindFirstChild("RenderTemplate")
    for _, child in ipairs(survivors) do
        if renderTemplate then
            Helpers.stripPreservingNestedEmit(child)
            child.Parent = renderTemplate
        else
            child:Destroy()
        end
    end
    return emitter
end

local function writeShape(TR, emitter, sourceAttachment, path, sag)
    local segments = math.clamp(math.floor(Helpers.attr(sourceAttachment, "Segments", 8)), 2, MAX_SEGMENTS)
    local jaggedness = Helpers.range(sourceAttachment, "Jaggedness", 0.5, 1)
    local offsetScale = Helpers.attr(sourceAttachment, "OffsetScale", 1)
    -- Forge offsets each interior point by jaggedness x OffsetScale x segment length,
    -- capped at 0.8 of it. Amplitude is a fraction of the whole bolt, so divide by the
    -- segment count; a decay of 1 keeps every subdivision level at that size, like
    -- Forge's per-point jitter.
    local amplitudeMin = math.min(jaggedness.Min * offsetScale, 0.8) / segments
    local amplitudeMax = math.min(jaggedness.Max * offsetScale, 0.8) / segments
    local refreshRate = math.max(Helpers.attr(sourceAttachment, "RefreshRate", 15), 0)

    TR.write(emitter, "SegmentCount", NumberRange.new(segments))
    TR.write(
        emitter,
        "Amplitude",
        NumberRange.new(math.min(amplitudeMin, amplitudeMax), math.max(amplitudeMin, amplitudeMax))
    )
    TR.write(emitter, "AmplitudeDecay", NumberRange.new(1))
    TR.write(emitter, "JitterRate", NumberRange.new(refreshRate))
    TR.write(emitter, "ShapeMode", "Jitter")
    TR.write(emitter, "Sag", NumberRange.new(sag))
    TR.write(emitter, "SagShape", NumberRange.new(1))
    TR.write(emitter, "DisplacementMode", "RigidLocal")
    TR.write(emitter, "EmissionDirection", Enum.NormalId.Front)
    TR.write(emitter, "Length", NumberRange.new(path.chordLength))
end

local function writeSpawn(TR, emitter, sourceAttachment, parent, hasEnd, report)
    local spread = sourceAttachment:GetAttribute("SpreadAngle")
    if typeof(spread) == "Vector3" and spread ~= Vector3.zero then
        if hasEnd then
            addWarning(report, sourceAttachment, "SpreadAngle is not applied to a bolt that ends on an End attachment.")
        else
            TR.write(emitter, "SpreadAngle", Vector2.new(spread.Y, spread.X))
            addWarning(
                report,
                sourceAttachment,
                "SpreadAngle converted as a cone around the bolt direction (approximate)."
            )
        end
    end

    if not (parent and parent:IsA("BasePart")) then
        return
    end
    local half = worldHalfExtents(parent)
    if half.Magnitude < 0.05 then
        return
    end
    TR.write(emitter, "PosMode", "Global")
    TR.write(emitter, "PosX", NumberRange.new(-half.X, half.X))
    TR.write(emitter, "PosY", NumberRange.new(-half.Y, half.Y))
    TR.write(emitter, "PosZ", NumberRange.new(-half.Z, half.Z))
    local shape = Helpers.attr(sourceAttachment, "Shape", "Box")
    local style = Helpers.attr(sourceAttachment, "ShapeStyle", "Volume")
    if shape ~= "Box" or style ~= "Volume" then
        addWarning(
            report,
            sourceAttachment,
            string.format(
                "spawn shape %s / %s converted as a box volume around the parent.",
                tostring(shape),
                tostring(style)
            )
        )
    end
end

local function reportUnmapped(sourceAttachment, path, report)
    local lengthStart = Helpers.attr(sourceAttachment, "Length_Start", 1)
    local lengthEnd = Helpers.attr(sourceAttachment, "Length_End", 1)
    if lengthStart < 1 or lengthEnd < 1 then
        addWarning(
            report,
            sourceAttachment,
            "Length below 1 (a short bolt travelling along the path) converted as a full-length bolt."
        )
    end
    if sourceAttachment:GetAttribute("ProjectileEnabled") == true then
        addWarning(report, sourceAttachment, "projectile flight after the path is not converted.")
    end
    local fillStart = Helpers.attr(sourceAttachment, "Fill_Transparency_Start", 1)
    local fillEnd = Helpers.attr(sourceAttachment, "Fill_Transparency_End", 1)
    if fillStart < 1 or fillEnd < 1 then
        addWarning(report, sourceAttachment, "the Fill highlight is not converted.")
    end
    local speedStart = Helpers.attr(sourceAttachment, "Speed_Start", 1)
    local speedEnd = Helpers.attr(sourceAttachment, "Speed_End", 1)
    if speedStart ~= 1 or speedEnd ~= 1 then
        addWarning(report, sourceAttachment, "Speed_Start / Speed_End time scaling is not converted.")
    end
    if path.isSCurve then
        addWarning(report, sourceAttachment, "the path bends both ways; converted as a single arc.")
    end
end

function LightningConverter.convert(ctx, sourceAttachment, report)
    local template = sourceAttachment:FindFirstChildOfClass("Part")
    if not (sourceAttachment:IsA("Attachment") and template) then
        addWarning(report, sourceAttachment, "needs to be an Attachment with a template Part; skipped.")
        report.skippedCount += 1
        sourceAttachment:Destroy()
        return
    end

    local parent = originParentOf(sourceAttachment)
    local samples, hasEnd = samplePath(sourceAttachment, parent, emissionFrame(sourceAttachment, parent))
    local path = samples and measurePath(samples)
    if not path then
        addWarning(report, sourceAttachment, "has no usable Points path (two anchors, start and end apart); skipped.")
        report.skippedCount += 1
        sourceAttachment:Destroy()
        return
    end

    local sag = path.bend.Magnitude / path.chordLength
    if sag < MIN_SAG then
        sag = 0
    end

    local nestedMode = Helpers.attr(sourceAttachment, "NestedEffectMode", "None")
    local emitter, transformError =
        buildEmitter(ctx, sourceAttachment, template, emitterCFrame(path, sag), nestedMode == "All")
    if not emitter then
        addWarning(report, sourceAttachment, "Transform failed (" .. tostring(transformError) .. "); skipped.")
        report.skippedCount += 1
        sourceAttachment:Destroy()
        return
    end

    local TR = ctx.TypeRegistry
    local timeline = Timeline.read(sourceAttachment)
    TR.write(emitter, "Lifetime", timeline.lifetime)
    TR.write(emitter, "Thickness", Timeline.thickness(timeline))
    TR.write(emitter, "Transparency", Timeline.transparency(timeline))
    TR.write(emitter, "Color", Timeline.color(timeline, template.Color))
    TR.write(
        emitter,
        "GrowthSpeed",
        NumberRange.new(timeline.duration > 0.02 and path.pathLength / timeline.duration or 0)
    )
    TR.write(emitter, "Rate", Helpers.attr(sourceAttachment, "Rate", 5))

    writeShape(TR, emitter, sourceAttachment, path, sag)
    writeSpawn(TR, emitter, sourceAttachment, parent, hasEnd, report)

    if hasEnd then
        local marker = Instance.new("Attachment")
        marker.Name = "BoltEnd"
        marker.Parent = emitter
        marker.WorldPosition = path.endPos
        local target = emitter:FindFirstChild("Target")
        if target and target:IsA("ObjectValue") then
            target.Value = marker
        end
        TR.write(emitter, "TargetMode", "Point")
    else
        TR.write(emitter, "TargetMode", "Directional")
    end

    emitter:SetAttribute("EmitCount", Helpers.attr(sourceAttachment, "EmitCount", 1))
    emitter:SetAttribute("EmitDelay", Helpers.attr(sourceAttachment, "EmitDelay", 0))
    emitter:SetAttribute("EmitDuration", Helpers.attr(sourceAttachment, "EmitDuration", 0))

    if nestedMode == "Head" or nestedMode == "Tail" then
        addWarning(
            report,
            sourceAttachment,
            "NestedEffectMode " .. nestedMode .. " (effects on one segment) is not converted."
        )
    elseif nestedMode == "All" then
        Helpers.wireEmitTarget(
            ctx,
            emitter,
            template,
            report,
            "EmitOnFinish",
            "OnDeath",
            "_OnDeath_EmitTargets",
            "Lightning '" .. sourceAttachment.Name .. "'"
        )
    end
    if timeline.retractAsFade then
        addWarning(report, sourceAttachment, "Retract dissipation converted as a fade-out.")
    end
    reportUnmapped(sourceAttachment, path, report)

    sourceAttachment:Destroy()
    report.successCount += 1
    report.mappedTypes.lightning = (report.mappedTypes.lightning or 0) + 1
end

return LightningConverter
