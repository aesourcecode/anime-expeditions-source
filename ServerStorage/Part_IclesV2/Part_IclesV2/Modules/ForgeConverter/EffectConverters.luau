--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    EffectConverters: rewrites each Forge effect in the cloned output tree into its Part-Icles
    equivalent, in place. Mesh, beam, particle, trail, spin and screen live here; bezier, lightning,
    sound, camera shake and shockwave dispatch to their own modules; tweeners are skipped.

    Mesh: Start becomes the emitter and End the morph target. Forge's curves drive the matching graphs,
    and the Speed_Curve time warp is baked into every graph (CurveSampling.buildSpeedWarp).
    Exact conversions count in successCount; shockwaves and screen parts in approxCount with a warning.
    A static spin Model (no rotation, scale change or position sync) stays a plain container.

    API:
      rewriteInPlace(ctx, node, kind, report)  the walker's dispatcher (init.luau)
      convertMesh, convertBeam, convertBeamInPlace, convertParticle, convertTrail, convertSpin, convertScreen
      convertShockwavePart, convertShockwaveContainer  re-exported from ShockwaveConverter
]]

local Helpers = require(script.Parent.Helpers)
local CurveSampling = require(script.Parent.CurveSampling)
local MeshAppearance = require(script.Parent.MeshAppearance)

local EffectConverters = {}

-- Returns srcAtt's counterpart on a copy of its part inside `host` (one copy per part,
-- kept in parentMirrors), or srcAtt itself when it is already inside host. The copy keeps
-- only the part's attachments, emptied: it marks where the ends are. Declared above
-- convertMesh, which calls it.
local function mirrorAttachmentInto(srcAtt, host, parentMirrors)
    if not srcAtt then
        return nil
    end
    local srcParent = srcAtt.Parent
    if not (srcParent and srcParent:IsA("BasePart")) then
        return nil
    end
    if srcParent:IsDescendantOf(host) then
        return srcAtt
    end
    local mirror = parentMirrors[srcParent]
    if not mirror then
        mirror = srcParent:Clone()
        for _, c in ipairs(mirror:GetChildren()) do
            if c:IsA("Attachment") then
                for _, held in ipairs(c:GetChildren()) do
                    held:Destroy()
                end
            else
                c:Destroy()
            end
        end
        mirror.Anchored = true
        mirror.CanCollide = false
        mirror.CanQuery = false
        mirror.CanTouch = false
        mirror.Transparency = 1
        mirror.Parent = host
        parentMirrors[srcParent] = mirror
    end
    return mirror:FindFirstChild(srcAtt.Name)
end

-- Rewrites a Forge mesh wrapper Model: an emitter made from Start replaces Start and End,
-- other children stay, and the wrapper's Forge attributes go.
function EffectConverters.convertMesh(ctx, sourceModel, report)
    local startPart = sourceModel:FindFirstChild("Start")
    local endPart = sourceModel:FindFirstChild("End")
    if not (startPart and endPart and startPart:IsA("BasePart") and endPart:IsA("BasePart")) then
        report.warnings[#report.warnings + 1] = "Mesh effect '"
            .. sourceModel:GetFullName()
            .. "' missing Start or End child; skipped."
        report.skippedCount += 1
        return
    end

    -- Named after the bundle, not "Start".
    local clone = startPart:Clone()
    clone.Name = sourceModel.Name .. "_Emitter"
    clone.Parent = sourceModel
    clone.Anchored = true
    clone.CanCollide = false
    clone.CanQuery = false
    clone.CanTouch = false

    -- Effect children and Attachments are detached before Transform: its strip would
    -- destroy the effects, and Attachments copied into the RenderTemplate would leave
    -- Trails pointing outside it, so every emitted copy's Trail would share the source's
    -- Attachments.
    local survivors = {}
    local nestedForgeBeams = {}
    for _, child in ipairs(clone:GetChildren()) do
        if child:IsA("Beam") then
            nestedForgeBeams[#nestedForgeBeams + 1] = child
            child.Parent = nil
        elseif
            child:IsA("ParticleEmitter")
            or child:IsA("Trail")
            or child:IsA("Sound")
            or child:IsA("BasePart")
            or child:IsA("Model")
            or child:IsA("Light")
            or child:IsA("Highlight")
            or child:IsA("Attachment")
        then
            survivors[#survivors + 1] = child
            child.Parent = nil
        end
    end

    -- Stale Transformed / IsEmitter markers would make stripAllForge skip the clone and
    -- Transform return early.
    Helpers.clearPartIclesMarkers(clone)

    -- The maths reads the untouched originals, so the clone drops every attribute and
    -- tag.
    Helpers.stripAllForge(clone)

    local ok, err = pcall(function()
        ctx.Part:Transform(clone)
    end)
    if not ok then
        report.warnings[#report.warnings + 1] =
            string.format("Transform errored on '%s': %s", sourceModel.Name, tostring(err))
        report.skippedCount += 1
        clone:Destroy()
        return
    end
    local cfgCheck = clone:FindFirstChild("PartIcleProperties")
    if not cfgCheck then
        report.warnings[#report.warnings + 1] = string.format(
            "'%s' (%s) was not recognized as a Transformable type  -  PartIcleProperties not created. Conversion skipped.",
            sourceModel.Name,
            clone.ClassName
        )
        report.skippedCount += 1
        clone:Destroy()
        return
    end

    -- Back into the RenderTemplate; Trail refs still point at the moved Attachments.
    -- Nested Beams usually end on parts outside the clone, so their ends are mirrored in,
    -- or they break when the source goes.
    local rt = clone:FindFirstChild("RenderTemplate")
    if rt then
        for _, p in ipairs(survivors) do
            -- Keeps the nested-emit attributes: without EmitDuration a Trail is never
            -- enabled after emit.
            Helpers.stripPreservingNestedEmit(p)
            p.Parent = rt
        end
        local nestedParentMirrors = {}
        for _, beam in ipairs(nestedForgeBeams) do
            beam.Parent = rt
            local newA0 = mirrorAttachmentInto(beam.Attachment0, rt, nestedParentMirrors)
            local newA1 = mirrorAttachmentInto(beam.Attachment1, rt, nestedParentMirrors)
            if newA0 then
                beam.Attachment0 = newA0
            end
            if newA1 then
                beam.Attachment1 = newA1
            end
            EffectConverters.convertBeamInPlace(ctx, beam, report)
        end
        if rt:IsA("BasePart") and startPart:IsA("BasePart") and startPart.CastShadow then
            pcall(function()
                rt.CastShadow = true
            end)
        end
    end

    -- Transform took the mesh, decals and nested effects into the RenderTemplate; the
    -- rest goes.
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

    local TR = ctx.TypeRegistry
    local lifetime = Helpers.readDuration(sourceModel)
    local meanLifetime = (lifetime.Min + lifetime.Max) / 2
    if meanLifetime <= 0 then
        meanLifetime = 1
    end

    TR.write(clone, "Lifetime", lifetime)
    local rate = Helpers.attr(sourceModel, "Rate")
    if rate then
        TR.write(clone, "Rate", rate)
    end

    local speedStartMult = Helpers.attr(sourceModel, "Speed_Start", 1)
    local speedEndMult = Helpers.attr(sourceModel, "Speed_End", 1)
    local speedCurve = sourceModel:GetAttribute("Speed_Curve")
    local speedDuration = Helpers.attr(sourceModel, "Speed_Duration", 0.1)

    -- Forge's effective lifespan, for the mean and for each end of the Lifetime range.
    local warpFn, effectiveLifespanMean =
        CurveSampling.buildSpeedWarp(speedStartMult, speedEndMult, speedCurve, speedDuration, meanLifetime)
    local teffMin = CurveSampling.solveLifespan(speedStartMult, speedEndMult, speedCurve, speedDuration, lifetime.Min)
    local teffMax = CurveSampling.solveLifespan(speedStartMult, speedEndMult, speedCurve, speedDuration, lifetime.Max)
    if teffMin ~= lifetime.Min or teffMax ~= lifetime.Max then
        TR.write(clone, "Lifetime", NumberRange.new(teffMin, teffMax))
    end

    -- MinInitRot / MaxInitRot and SpreadAngle both set the initial pose: X and Y widen by
    -- the spread; Forge does not use SpreadAngle.Z.
    local minRot = sourceModel:GetAttribute("MinInitRot") or Vector3.zero
    local maxRot = sourceModel:GetAttribute("MaxInitRot") or Vector3.zero
    local spread = sourceModel:GetAttribute("SpreadAngle") or Vector3.zero
    if typeof(minRot) ~= "Vector3" then
        minRot = Vector3.zero
    end
    if typeof(maxRot) ~= "Vector3" then
        maxRot = Vector3.zero
    end
    if typeof(spread) ~= "Vector3" then
        spread = Vector3.zero
    end
    -- Forge applies the rolled rotation twice unless RotAroundOrigin moves one in front
    -- of the travel offset, so a mesh that spins in place shows double the angle.
    local rotAroundOrigin = sourceModel:GetAttribute("RotAroundOrigin") == true
    local selfRotFactor = rotAroundOrigin and 1 or 2

    -- Rotation is a Start -> End CFrame tween (RotMode OverLife) or Part_RotSpeed spin
    -- (RotMode Speed); RotMode holds one, and the spin wins when set. Forge's RotSpeed is
    -- radians per second, tweened over the whole life; Part-Icles' is degrees per second.
    local rotCurve = sourceModel:GetAttribute("Part_RotSpeed_Curve")
    local rotSpeedStartRange = Helpers.range(sourceModel, "Part_RotSpeed_Start", 0, 0)
    local rotSpeedEndRange = Helpers.range(sourceModel, "Part_RotSpeed_End", 0, 0)
    -- A range symmetric around 0 (spin either way) has a mean of 0: its larger end keeps
    -- the rate, and the sign comes from the initial rotation.
    local function _repRate(range)
        local mid = (range.Min + range.Max) * 0.5
        if math.abs(mid) < 1e-6 then
            return math.max(math.abs(range.Min), math.abs(range.Max))
        end
        return mid
    end
    local rotSpeedMeanStart = _repRate(rotSpeedStartRange)
    local rotSpeedMeanEnd = _repRate(rotSpeedEndRange)
    -- Forge spins an axis only when its rolled initial rotation is non-zero
    -- (initRot:Sign()). A range that spans zero rolls either direction per emit; the
    -- positive one is kept.
    local function axisSign(minValue, maxValue)
        if minValue == 0 and maxValue == 0 then
            return 0
        end
        if (minValue + maxValue) * 0.5 < 0 then
            return -1
        end
        return 1
    end
    local sX = axisSign(minRot.X, maxRot.X)
    local sY = axisSign(minRot.Y, maxRot.Y)
    local sZ = axisSign(minRot.Z, maxRot.Z)
    local spinsAnyAxis = sX ~= 0 or sY ~= 0 or sZ ~= 0
    local hasRotSpeed = spinsAnyAxis and (math.abs(rotSpeedMeanStart) > 1e-6 or math.abs(rotSpeedMeanEnd) > 1e-6)

    if hasRotSpeed then
        local RAD_TO_DEG = math.deg(1)
        local degStart = rotSpeedMeanStart * RAD_TO_DEG * selfRotFactor
        local degEnd = rotSpeedMeanEnd * RAD_TO_DEG * selfRotFactor

        -- Linear over the life; Part_RotSpeed_Curve is not applied.
        TR.write(clone, "RotMode", "Speed")
        TR.write(clone, "RotSpeedX", Helpers.seq2(degStart * sX, degEnd * sX))
        TR.write(clone, "RotSpeedY", Helpers.seq2(degStart * sY, degEnd * sY))
        TR.write(clone, "RotSpeedZ", Helpers.seq2(degStart * sZ, degEnd * sZ))
    else
        -- OverLife adds to the spawn rotation (Start's), so the graphs run from 0 to the
        -- Start -> End delta. tweenableEulerDeg avoids the YXZ alias of single-axis turns
        -- past 90 degrees.
        local deltaRot = (startPart.CFrame:Inverse() * endPart.CFrame).Rotation
        local dRX, dRY, dRZ = Helpers.tweenableEulerDeg(deltaRot)
        TR.write(clone, "RotSpeedX", CurveSampling.seqLerpCurved(0, dRX, rotCurve, nil, warpFn))
        TR.write(clone, "RotSpeedY", CurveSampling.seqLerpCurved(0, dRY, rotCurve, nil, warpFn))
        TR.write(clone, "RotSpeedZ", CurveSampling.seqLerpCurved(0, dRZ, rotCurve, nil, warpFn))
    end
    local rotMinX = math.min(minRot.X, maxRot.X) * selfRotFactor - spread.X
    local rotMaxX = math.max(minRot.X, maxRot.X) * selfRotFactor + spread.X
    local rotMinY = math.min(minRot.Y, maxRot.Y) * selfRotFactor - spread.Y
    local rotMaxY = math.max(minRot.Y, maxRot.Y) * selfRotFactor + spread.Y
    local rotMinZ = math.min(minRot.Z, maxRot.Z) * selfRotFactor
    local rotMaxZ = math.max(minRot.Z, maxRot.Z) * selfRotFactor
    if rotMinX ~= 0 or rotMaxX ~= 0 then
        TR.write(clone, "RotX", NumberRange.new(rotMinX, rotMaxX))
    end
    if rotMinY ~= 0 or rotMaxY ~= 0 then
        TR.write(clone, "RotY", NumberRange.new(rotMinY, rotMaxY))
    end
    if rotMinZ ~= 0 or rotMaxZ ~= 0 then
        TR.write(clone, "RotZ", NumberRange.new(rotMinZ, rotMaxZ))
    end

    -- Forge authors the visible scale on the SpecialMesh; Size is only the hull.
    local startMesh = startPart:FindFirstChildOfClass("SpecialMesh")
    local endMesh = endPart:FindFirstChildOfClass("SpecialMesh")
    local startSize = (startMesh and startMesh.Scale) or startPart.Size
    local endSize = (endMesh and endMesh.Scale) or endPart.Size
    -- The Size graphs drive SpecialMesh.Scale when both ends carry one, which Forge
    -- tweens on Mesh_Scale_Curve; a bare part tweens Size on Part_Size_Curve.
    local sizeCurve = sourceModel:GetAttribute("Part_Size_Curve")
    if startMesh and endMesh then
        sizeCurve = sourceModel:GetAttribute("Mesh_Scale_Curve") or sizeCurve
    end
    TR.write(clone, "SizeX", CurveSampling.seqLerpCurved(startSize.X, endSize.X, sizeCurve, nil, warpFn))
    TR.write(clone, "SizeY", CurveSampling.seqLerpCurved(startSize.Y, endSize.Y, sizeCurve, nil, warpFn))
    TR.write(clone, "SizeZ", CurveSampling.seqLerpCurved(startSize.Z, endSize.Z, sizeCurve, nil, warpFn))

    -- Forge lerps Start -> End along Part_CFrame_Curve; each PosOffset axis runs from 0
    -- to the delta in Start's frame.
    local startCF = startPart.CFrame
    local endCF = endPart.CFrame
    local deltaLocal = (startCF:Inverse() * endCF).Position
    local cfCurve = sourceModel:GetAttribute("Part_CFrame_Curve")
    TR.write(clone, "PosOffsetX", CurveSampling.seqLerpCurved(0, deltaLocal.X, cfCurve, nil, warpFn))
    TR.write(clone, "PosOffsetY", CurveSampling.seqLerpCurved(0, deltaLocal.Y, cfCurve, nil, warpFn))
    TR.write(clone, "PosOffsetZ", CurveSampling.seqLerpCurved(0, deltaLocal.Z, cfCurve, nil, warpFn))
    -- Forge turns the path by the per-emit SpreadAngle and, with RotAroundOrigin, by the
    -- rolled rotation: "Local" follows each particle's roll. A plain initial rotation
    -- spins the mesh in place, so the path keeps the emitter's frame ("RigidLocal").
    local pathFollowsRoll = rotAroundOrigin or spread ~= Vector3.zero
    TR.write(clone, "DisplacementMode", pathFollowsRoll and "Local" or "RigidLocal")

    MeshAppearance.apply(ctx, sourceModel, startPart, endPart, clone, warpFn)

    -- Forge holds the finished mesh for DestroyDelay seconds before removing it.
    local destroyDelay = Helpers.attr(sourceModel, "DestroyDelay", 0)
    if typeof(destroyDelay) == "number" and destroyDelay > 0 then
        TR.write(clone, "PartLife", destroyDelay)
    end

    local emitCount = Helpers.attr(sourceModel, "EmitCount", 1)
    local emitDelay = Helpers.attr(sourceModel, "EmitDelay", 0)
    local emitDur = Helpers.attr(sourceModel, "EmitDuration", 0)
    clone:SetAttribute("EmitCount", emitCount)
    clone:SetAttribute("EmitDelay", emitDelay)
    clone:SetAttribute("EmitDuration", emitDur)

    -- Forge keeps the mesh alive for its longest flipbook pass, so a longer pass extends
    -- Lifetime.
    local frameCount, longestPass = MeshAppearance.applyFlipbooks(startPart, clone)
    if frameCount > 0 then
        report.warnings[#report.warnings + 1] =
            string.format("Imported %d flipbook frames for '%s'.", frameCount, sourceModel.Name)
        if longestPass > teffMax then
            TR.write(clone, "Lifetime", NumberRange.new(longestPass))
        end
    end

    -- Start / End were only inputs; the wrapper's other children stay.
    startPart:Destroy()
    endPart:Destroy()

    -- stripAllForge skips the Transformed emitter, so its attributes survive.
    Helpers.stripAllForge(sourceModel)

    report.successCount += 1
    report.mappedTypes.mesh = (report.mappedTypes.mesh or 0) + 1
end

-- Reads the beam's Forge attributes, strips them, Transforms the beam and writes its
-- graphs. The caller parents it and fixes its attachments.
function EffectConverters.convertBeamInPlace(ctx, beam, report)
    -- Read before the strip.
    local function _meanRange(v)
        return typeof(v) == "NumberRange" and ((v.Min + v.Max) / 2) or v
    end
    local widthData = {}
    for _, prop in ipairs({ "Width0", "Width1", "CurveSize0", "CurveSize1" }) do
        widthData[prop] = {
            s = _meanRange(beam:GetAttribute(prop .. "_Start")),
            e = _meanRange(beam:GetAttribute(prop .. "_End"))
        }
    end
    local tStart = _meanRange(beam:GetAttribute("Transparency_Scale_Start")) or 0
    local tEnd = _meanRange(beam:GetAttribute("Transparency_Scale_End")) or tStart
    local txStart = _meanRange(beam:GetAttribute("Speed_Texture_Start"))
    local txEnd = txStart and (_meanRange(beam:GetAttribute("Speed_Texture_End")) or txStart) or nil
    local emitDelay = Helpers.attr(beam, "EmitDelay", 0)
    local emitDuration = Helpers.attr(beam, "EmitDuration", 0)
    local durHost = beam.Parent and beam.Parent:IsA("Model") and beam.Parent or beam
    local lifetime = Helpers.readDuration(durHost)

    Helpers.clearPartIclesMarkers(beam)
    Helpers.stripAllForge(beam)
    ctx.Part:Transform(beam)

    local TR = ctx.TypeRegistry
    TR.write(beam, "Lifetime", lifetime)
    for _, prop in ipairs({ "Width0", "Width1", "CurveSize0", "CurveSize1" }) do
        local s = widthData[prop].s
        local e = widthData[prop].e or s
        if s ~= nil then
            TR.write(beam, prop, Helpers.seq2(s, e))
        end
    end
    if txStart then
        TR.write(beam, "TextureSpeed", Helpers.seq2(txStart, txEnd))
    end

    -- Beam transparency lives in GraphBlender states: state 1 (from Transform) takes the
    -- start scale, and a state 2 at Time 1 the end scale when it differs.
    local authoredTransparency = beam.Transparency
    local gb = beam:FindFirstChild("GraphBlender")
    if gb then
        local state1 = gb:FindFirstChild("1")
        if state1 then
            state1:SetAttribute("Transparency", Helpers.applyTransparencyScale(authoredTransparency, tStart))
        end
        if math.abs(tStart - tEnd) > 1e-3 then
            local state2 = Instance.new("Configuration")
            state2.Name = "2"
            state2:SetAttribute("Time", 1)
            state2:SetAttribute("Transparency", Helpers.applyTransparencyScale(authoredTransparency, tEnd))
            state2:SetAttribute("Color", beam.Color)
            state2:SetAttribute("_AutoTime", true)
            state2.Parent = gb
        end
    end

    beam:SetAttribute("EmitCount", 1)
    beam:SetAttribute("EmitDelay", emitDelay)
    beam:SetAttribute("EmitDuration", emitDuration)

    report.successCount += 1
    report.mappedTypes.beam = (report.mappedTypes.beam or 0) + 1
end

-- Rewrites a cloned Forge Beam in place, mirroring ends that lie outside the converted
-- tree.
function EffectConverters.convertBeam(ctx, beam, report)
    local host = beam.Parent or workspace
    local parentMirrors = {}
    -- An end needs a copy of its part only outside the converted tree (ctx.convertRoot)
    -- and off the beam's own part. Copying the beam's own part into its attachment would
    -- nest the part, beams and all, once per beam: 2^n copies, enough to stop Studio.
    local function outside(attachment)
        if not attachment then
            return false
        end
        if ctx.convertRoot and attachment:IsDescendantOf(ctx.convertRoot) then
            return false
        end
        local part = attachment.Parent
        return not (part == host or host:IsDescendantOf(part))
    end
    local newA0 = outside(beam.Attachment0) and mirrorAttachmentInto(beam.Attachment0, host, parentMirrors)
    local newA1 = outside(beam.Attachment1) and mirrorAttachmentInto(beam.Attachment1, host, parentMirrors)
    if newA0 then
        beam.Attachment0 = newA0
    end
    if newA1 then
        beam.Attachment1 = newA1
    end
    EffectConverters.convertBeamInPlace(ctx, beam, report)
end

-- Swaps a raw ParticleEmitter's Forge attributes for the three nested-emit attributes.
function EffectConverters.convertParticle(_ctx, pe, report)
    local emitCount = Helpers.attr(pe, "EmitCount", 1)
    local emitDelay = Helpers.attr(pe, "EmitDelay", 0)
    local emitDuration = Helpers.attr(pe, "EmitDuration", 0)

    Helpers.stripAllForge(pe)

    pe:SetAttribute("EmitCount", emitCount)
    pe:SetAttribute("EmitDelay", emitDelay)
    pe:SetAttribute("EmitDuration", emitDuration)

    report.successCount += 1
    report.mappedTypes.particle = (report.mappedTypes.particle or 0) + 1
end

-- Same for a Trail. EmitDuration defaults to infinite so the Trail stays on through each
-- emit until the particle ends.
function EffectConverters.convertTrail(_ctx, trail, report)
    local emitDelay = Helpers.attr(trail, "EmitDelay", 0)
    local emitDuration = Helpers.attr(trail, "EmitDuration", math.huge)

    Helpers.stripAllForge(trail)

    trail:SetAttribute("EmitDelay", emitDelay)
    trail:SetAttribute("EmitDuration", emitDuration)
    trail.Enabled = false
    report.successCount += 1
    report.mappedTypes.trail = (report.mappedTypes.trail or 0) + 1
end

-- The spin Model itself is transformed as a Model. Nested emitters converted earlier stay
-- inside (stripAllForge skips Transformed subtrees) and fire with each emit.
function EffectConverters.convertSpin(ctx, sourceModel, report)
    if not sourceModel.PrimaryPart then
        report.warnings[#report.warnings + 1] = "Spin model '" .. sourceModel.Name .. "' has no PrimaryPart; skipped."
        report.skippedCount += 1
        return
    end

    local dur = NumberRange.new(Helpers.attr(sourceModel, "SpinDuration", 1))
    local spinRot = sourceModel:GetAttribute("SpinRotation")
    local sStart = Helpers.attr(sourceModel, "Scale_Start", 1)
    local sEnd = Helpers.attr(sourceModel, "Scale_End", sStart)
    local emitCount = Helpers.attr(sourceModel, "EmitCount", 1)
    local emitDelay = Helpers.attr(sourceModel, "EmitDelay", 0)
    local emitDuration = Helpers.attr(sourceModel, "EmitDuration", 0)

    -- Stale markers would make stripAllForge skip and Transform return early.
    Helpers.clearPartIclesMarkers(sourceModel)

    Helpers.stripAllForge(sourceModel)
    ctx.Part:Transform(sourceModel)

    local TR = ctx.TypeRegistry
    TR.write(sourceModel, "Lifetime", dur)

    if typeof(spinRot) == "Vector3" then
        local meanDur = (dur.Min + dur.Max) / 2
        local denom = meanDur > 0 and meanDur or 1
        TR.write(sourceModel, "RotSpeedX", Helpers.seq2(spinRot.X / denom, spinRot.X / denom))
        TR.write(sourceModel, "RotSpeedY", Helpers.seq2(spinRot.Y / denom, spinRot.Y / denom))
        TR.write(sourceModel, "RotSpeedZ", Helpers.seq2(spinRot.Z / denom, spinRot.Z / denom))
    end

    TR.write(sourceModel, "SizeX", Helpers.seq2(sStart, sEnd))
    TR.write(sourceModel, "SizeY", Helpers.seq2(sStart, sEnd))
    TR.write(sourceModel, "SizeZ", Helpers.seq2(sStart, sEnd))

    sourceModel:SetAttribute("EmitCount", emitCount)
    sourceModel:SetAttribute("EmitDelay", emitDelay)
    sourceModel:SetAttribute("EmitDuration", emitDuration)

    report.successCount += 1
    report.mappedTypes.spin = (report.mappedTypes.spin or 0) + 1
end

local ShockwaveConverter = require(script.Parent.ShockwaveConverter)
local BezierConverter = require(script.Parent.BezierConverter)
local LightningConverter = require(script.Parent.LightningConverter)
local SoundConverter = require(script.Parent.SoundConverter)
local CameraShakeConverter = require(script.Parent.CameraShakeConverter)
EffectConverters.convertShockwavePart = ShockwaveConverter.convertShockwavePart
EffectConverters.convertShockwaveContainer = ShockwaveConverter.convertShockwaveContainer

-- The walker's dispatcher (init.luau). Wrappers (mesh, spin) keep their Model; attachment
-- kinds (bezier, lightning, shockwave_attachment) replace the attachment with an emitter
-- Part; leaves are rewritten in place.
function EffectConverters.rewriteInPlace(ctx, node, kind, report)
    if kind == "mesh" then
        EffectConverters.convertMesh(ctx, node, report)
        return
    end
    if kind == "spin" then
        EffectConverters.convertSpin(ctx, node, report)
        return
    end
    if kind == "static_model" then
        Helpers.stripOwnForge(node)
        return
    end
    if kind == "particle" then
        EffectConverters.convertParticle(ctx, node, report)
        return
    end
    if kind == "trail" then
        EffectConverters.convertTrail(ctx, node, report)
        return
    end
    if kind == "sound" then
        SoundConverter.convert(ctx, node, report)
        return
    end
    if kind == "camera_shake" then
        CameraShakeConverter.convert(ctx, node, report)
        return
    end
    if kind == "screen" then
        EffectConverters.convertScreen(ctx, node, report)
        return
    end
    if kind == "beam" then
        EffectConverters.convertBeam(ctx, node, report)
        return
    end
    if kind == "bezier" then
        BezierConverter.convert(ctx, node, report)
        return
    end
    if kind == "lightning" then
        LightningConverter.convert(ctx, node, report)
        return
    end
    if kind == "shockwave_attachment" then
        ShockwaveConverter.rewriteShockwave(ctx, node, nil, report)
        return
    end
    if kind == "skip:lightning" or kind == "skip:camera_shake" or kind == "skip:tweener" then
        local label = kind:sub(6)
        report.skippedCount += 1
        report.mappedTypes.skipped[label] = (report.mappedTypes.skipped[label] or 0) + 1
        report.warnings[#report.warnings + 1] =
            string.format("Skipped %s effect '%s' (not supported by Part-Icles V2).", label, node.Name)
        -- The skipped node goes so its Forge tag does not linger in the output.
        node:Destroy()
        return
    end
end

-- A screen-space part becomes a plain world-space Part.
function EffectConverters.convertScreen(_ctx, part, report)
    Helpers.stripAllForge(part)
    part.Anchored = true
    report.warnings[#report.warnings + 1] = "Screen-space part '"
        .. part.Name
        .. "' converted as worldspace Part. Camera-relative behavior is not preserved; reauthor in Studio if needed."
    report.approxCount += 1
    report.mappedTypes.screen = (report.mappedTypes.screen or 0) + 1
end

return EffectConverters
