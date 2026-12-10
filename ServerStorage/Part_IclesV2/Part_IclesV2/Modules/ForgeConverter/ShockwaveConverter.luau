--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ShockwaveConverter: turns a Forge Shockwave Attachment (Ring, Line or Debris) into a Part-Icles Part
    emitter. The visual Part is cloned, stripped and transformed, keeping its Material and Reflectance;
    the Forge attributes become graphs, and an OnEmit Module (ShockwaveModules) does the per-spawn work.
    Size and transparency hold, then ramp over the last *_Duration of the life, as Forge's delayed
    tweens do. Forge's ground raycast (Ring, Line) and physics step (Debris) are approximated, so every
    shockwave counts in approxCount.

    API:
      rewriteShockwave(ctx, sourceAtt, kind, report)  replaces the attachment with the emitter
      convertShockwavePart(ctx, sourcePart, container, report, kind, sourceAtt)
      convertShockwaveContainer(ctx, sourceModel, container, report, kind, sourceAtt)  first Part only
]]

local Helpers = require(script.Parent.Helpers)
local ShockwaveModules = require(script.Parent.ShockwaveModules)
local CurveSampling = require(script.Parent.CurveSampling)
local EventsSchema = require(script.Parent.Parent.Part.EventsSchema)

local ShockwaveConverter = {}

-- Forge's defaults.
local DEFAULT_MIN_SIZE = Vector3.new(2, 1, 2)
local DEFAULT_MAX_SIZE = Vector3.new(3, 2, 3)
local DEFAULT_OFFSET = Vector3.zero
local DEFAULT_DIR_LINE = Vector3.new(0, 0, -1)
local DEFAULT_MIN_DIR = -Vector3.one
local DEFAULT_MAX_DIR = Vector3.one

local function _vec3Attr(inst, name, default)
    local v = inst:GetAttribute(name)
    if typeof(v) == "Vector3" then
        return v
    end
    return default
end

local function _sizePair(sourcePart)
    return _vec3Attr(sourcePart, "MinSize", DEFAULT_MIN_SIZE), _vec3Attr(sourcePart, "MaxSize", DEFAULT_MAX_SIZE)
end

-- Clones the source Part into container, strips and transforms it, and puts the source's
-- Material and Reflectance back on the RenderTemplate.
local function _cloneAndTransform(ctx, sourcePart, container)
    local srcMaterial = sourcePart:IsA("BasePart") and sourcePart.Material or nil
    local srcReflectance = sourcePart:IsA("BasePart") and sourcePart.Reflectance or nil

    local clone = sourcePart:Clone()
    clone.Anchored = true
    clone.CanCollide = false
    clone.CanQuery = false
    clone.CanTouch = false
    Helpers.clearPartIclesMarkers(clone)
    Helpers.stripAllForge(clone)
    clone.Parent = container
    ctx.Part:Transform(clone)
    local rt = clone:FindFirstChild("RenderTemplate")
    if rt and rt:IsA("BasePart") and srcMaterial then
        rt.Material = srcMaterial
        rt.Reflectance = srcReflectance
    end
    return clone
end

-- Spawn x startScale, held at full, then x endScale, with the MinSize..MaxSize random as
-- the keypoint envelope. Forge tweens in over Size_Start_Duration and out over
-- Size_End_Duration.
local function _writeSizeGraphs(
    ctx,
    clone,
    sourcePart,
    lifetimeMean,
    startScale,
    endScale,
    sizeStartDur,
    sizeEndDur,
    scaleStart,
    scaleEnd
)
    local minSize, maxSize = _sizePair(sourcePart)
    -- Line's Scale_Start / Scale_End; 1 for Ring and Debris.
    scaleStart = scaleStart or 1
    scaleEnd = scaleEnd or scaleStart
    local TR = ctx.TypeRegistry
    local axes = { X = "SizeX", Y = "SizeY", Z = "SizeZ" }
    local t1 = math.clamp(sizeStartDur / lifetimeMean, 0, 1)
    local t2 = math.clamp(1 - sizeEndDur / lifetimeMean, t1, 1)
    for component, prop in pairs(axes) do
        local mid = (minSize[component] + maxSize[component]) * 0.5
        local env = (maxSize[component] - minSize[component]) * 0.5
        -- The held value is one number, so the scale ramp is averaged.
        local body = mid * ((scaleStart + scaleEnd) * 0.5)
        local bodyEnv = env * ((scaleStart + scaleEnd) * 0.5)
        local startVal = body * startScale
        local endVal = body * endScale
        local startEnv = bodyEnv * startScale
        local endEnv = bodyEnv * endScale
        local kps = {
            NumberSequenceKeypoint.new(0, math.max(0, startVal), math.abs(startEnv))
        }
        if t1 > 0 and t1 < 1 then
            kps[#kps + 1] = NumberSequenceKeypoint.new(t1, body, math.abs(bodyEnv))
        end
        if t2 < 1 and t2 > t1 then
            kps[#kps + 1] = NumberSequenceKeypoint.new(t2, body, math.abs(bodyEnv))
        end
        kps[#kps + 1] = NumberSequenceKeypoint.new(1, math.max(0, endVal), math.abs(endEnv))
        TR.write(clone, prop, NumberSequence.new(kps))
    end
end

-- tStart held until the last Transparency_Duration, then ramped to tEnd. Equal values
-- skip the fade: the shrink hides the particle.
local function _writeTransparency(ctx, clone, sourcePart, lifetimeMean, defaultEnd)
    local TR = ctx.TypeRegistry
    local tStart = Helpers.attr(sourcePart, "Transparency_Start", 0)
    local tEnd = Helpers.attr(sourcePart, "Transparency_End", defaultEnd)
    if tStart == tEnd then
        TR.write(clone, "Transparency", Helpers.seq2(tStart, tStart))
        return
    end
    local tpDur = Helpers.attr(sourcePart, "Transparency_Duration", 0.5)
    local holdEnd = math.clamp(1 - tpDur / lifetimeMean, 0, 1)
    TR.write(clone, "Transparency", Helpers.lateRampSeq(tStart, tEnd, holdEnd))
end

-- offsetStart -> BaseOffset -> offsetEnd over the start and end durations; nothing when
-- all are zero.
local function _writeOffsetGraphs(ctx, clone, sourcePart, lifetimeMean)
    local baseOffset = _vec3Attr(sourcePart, "BaseOffset", DEFAULT_OFFSET)
    local offsetStart = _vec3Attr(sourcePart, "Offset_Start", baseOffset)
    local offsetEnd = _vec3Attr(sourcePart, "Offset_End", baseOffset)
    if offsetStart == DEFAULT_OFFSET and baseOffset == DEFAULT_OFFSET and offsetEnd == DEFAULT_OFFSET then
        return
    end
    local startDur = Helpers.attr(sourcePart, "Offset_Start_Duration", 0.5)
    local endDur = Helpers.attr(sourcePart, "Offset_End_Duration", 0.5)
    local tMid = math.clamp(startDur / lifetimeMean, 0, 1)
    local tEndStart = math.clamp(1 - endDur / lifetimeMean, tMid, 1)
    local TR = ctx.TypeRegistry
    TR.write(clone, "PosOffsetX", Helpers.threeStageSeq(offsetStart.X, baseOffset.X, offsetEnd.X, tMid, tEndStart))
    TR.write(clone, "PosOffsetY", Helpers.threeStageSeq(offsetStart.Y, baseOffset.Y, offsetEnd.Y, tMid, tEndStart))
    TR.write(clone, "PosOffsetZ", Helpers.threeStageSeq(offsetStart.Z, baseOffset.Z, offsetEnd.Z, tMid, tEndStart))
    -- Forge authors offsets in the spawn frame.
    TR.write(clone, "DisplacementMode", "Local")
end

-- Forge tilts each piece inward by atan(height / length) about its tangent, which is the
-- spawn-local Z after RotYEven: RotZ = +atan(meanH / meanL).
local function _writeInwardTilt(ctx, clone, sourcePart)
    local minSize, maxSize = _sizePair(sourcePart)
    local meanH = (minSize.Y + maxSize.Y) * 0.5
    local meanL = (minSize.Z + maxSize.Z) * 0.5
    if meanL <= 0 then
        return
    end
    local tiltDeg = math.deg(math.atan(meanH / meanL))
    if math.abs(tiltDeg) < 0.5 then
        return
    end
    ctx.TypeRegistry.write(clone, "RotZ", NumberRange.new(tiltDeg))
end

-- Ring: Segments pieces in a circle, each placed by the OnEmit raycast.
local function _convertRing(ctx, clone, sourcePart, report, lifetime, lifetimeMean, sourceAtt)
    local TR = ctx.TypeRegistry
    local radius = Helpers.attr(sourcePart, "Radius", 5)
    local segments = Helpers.attr(sourcePart, "Segments", 7)
    clone:SetAttribute("EmitCount", segments)
    clone:SetAttribute("EmitDelay", Helpers.attr(sourcePart, "EmitDelay", 0))
    clone:SetAttribute("EmitDuration", Helpers.attr(sourcePart, "EmitDuration", 0))

    -- The OnEmit Module places and turns each piece; zero Speed and RotSpeed keep the
    -- engine from moving it after.
    TR.write(clone, "Speed", Helpers.seq2(0, 0))
    TR.write(clone, "RotMode", "Speed")
    TR.write(clone, "RotSpeedX", Helpers.seq2(0, 0))
    TR.write(clone, "RotSpeedY", Helpers.seq2(0, 0))
    TR.write(clone, "RotSpeedZ", Helpers.seq2(0, 0))

    local scaleStartV = _vec3Attr(sourcePart, "SizeScaleStart", Vector3.zero)
    local scaleEndV = _vec3Attr(sourcePart, "SizeScaleEnd", Vector3.zero)
    local sizeStartDur = Helpers.attr(sourcePart, "Size_Start_Duration", 0.5)
    local sizeEndDur = Helpers.attr(sourcePart, "Size_End_Duration", 0.5)
    _writeSizeGraphs(ctx, clone, sourcePart, lifetimeMean, scaleStartV.X, scaleEndV.X, sizeStartDur, sizeEndDur, 1, 1)

    -- OnEmit may override a piece's Transparency with the surface it hits.
    _writeTransparency(ctx, clone, sourcePart, lifetimeMean, 0)

    local minSize, maxSize = _sizePair(sourcePart)
    local meanH = (minSize.Y + maxSize.Y) * 0.5
    local meanL = math.max((minSize.Z + maxSize.Z) * 0.5, 0.001)

    -- Ray settings live on the Shockwave Attachment.
    local rayDir = Vector3.new(0, -50, 0)
    local rayColGroup, filterTag, filterType = "Default", "", "Exclude"
    local ignoreWater, ignoreCanCollide = true, false
    if sourceAtt then
        rayDir = _vec3Attr(sourceAtt, "RayDirection", rayDir)
        rayColGroup = Helpers.attr(sourceAtt, "RayCollisionGroup", rayColGroup)
        filterTag = Helpers.attr(sourceAtt, "FilterTag", filterTag)
        filterType = Helpers.attr(sourceAtt, "FilterType", filterType)
        local iw = Helpers.attr(sourceAtt, "IgnoreWater", true)
        ignoreWater = iw == nil and true or iw
        ignoreCanCollide = Helpers.attr(sourceAtt, "IgnoreCanCollide", false) == true
    end

    -- OnEmit: per-slot raycast down, surface-aligned Teleport, inward tilt, and the hit
    -- surface's colour, material and transparency.
    local emitCfg = EventsSchema.ensureEvent(clone, "OnEmit")
    if emitCfg then
        emitCfg:SetAttribute("Enabled", true)
        emitCfg:SetAttribute("ScriptEnabled", true)
        emitCfg:SetAttribute("ChainDepthLimit", 4)
        local existing = emitCfg:FindFirstChild("Module")
        if existing then
            existing:Destroy()
        end
        local module = Instance.new("ModuleScript")
        module.Name = "Module"
        module.Source = ShockwaveModules.buildRingOnEmit({
            radius = radius,
            segments = segments,
            rayDir = rayDir,
            rayColGroup = rayColGroup,
            filterTag = filterTag,
            filterType = filterType,
            ignoreWater = ignoreWater,
            ignoreCanCollide = ignoreCanCollide,
            meanHeight = meanH,
            meanLength = meanL
        })
        module.Parent = emitCfg
    end

    Helpers.wireEmitTarget(
        ctx,
        clone,
        sourcePart,
        report,
        "EmitOnFinish",
        "OnDeath",
        "_OnDeath_EmitTargets",
        "Ring '" .. sourcePart.Name .. "'"
    )
end

-- Line: pieces spread along Direction over Duration, each placed by the OnEmit raycast.
local function _convertLine(ctx, clone, sourcePart, report, lifetime, lifetimeMean, sourceAtt)
    local TR = ctx.TypeRegistry
    local fixedAmount = Helpers.attr(sourcePart, "FixedAmount", 0)
    local duration = math.max(Helpers.attr(sourcePart, "Duration", 1), 0.001)
    local rateStart = Helpers.attr(sourcePart, "Rate_Start", 30)
    local rateEnd = Helpers.attr(sourcePart, "Rate_End", rateStart)
    local rate
    if fixedAmount > 0 then
        rate = fixedAmount / duration
    else
        rate = (rateStart + rateEnd) * 0.5 -- averaged; warned below
    end

    -- Rate only, over Duration: EmitCount 0 drops the burst Part-Icles fires before the
    -- rate loop.
    clone:SetAttribute("EmitCount", 0)
    clone:SetAttribute("EmitDelay", Helpers.attr(sourcePart, "EmitDelay", 0))
    clone:SetAttribute("EmitDuration", duration)
    TR.write(clone, "Rate", rate)

    -- As in Ring, OnEmit places each piece.
    TR.write(clone, "Speed", Helpers.seq2(0, 0))
    TR.write(clone, "RotMode", "Speed")
    TR.write(clone, "RotSpeedX", Helpers.seq2(0, 0))
    TR.write(clone, "RotSpeedY", Helpers.seq2(0, 0))
    TR.write(clone, "RotSpeedZ", Helpers.seq2(0, 0))

    -- A Scale_Start / End ramp makes OnEmit set each piece's size, which overrides this
    -- envelope.
    local scaleStartV = _vec3Attr(sourcePart, "SizeScaleStart", Vector3.zero)
    local scaleEndV = _vec3Attr(sourcePart, "SizeScaleEnd", Vector3.zero)
    local sizeStartDur = Helpers.attr(sourcePart, "Size_Start_Duration", 0.5)
    local sizeEndDur = Helpers.attr(sourcePart, "Size_End_Duration", 0.5)
    _writeSizeGraphs(ctx, clone, sourcePart, lifetimeMean, scaleStartV.X, scaleEndV.X, sizeStartDur, sizeEndDur, 1, 1)

    _writeTransparency(ctx, clone, sourcePart, lifetimeMean, 0)

    local minSize, maxSize = _sizePair(sourcePart)
    local meanH = (minSize.Y + maxSize.Y) * 0.5
    local meanL = math.max((minSize.Z + maxSize.Z) * 0.5, 0.001)

    local lineDir = _vec3Attr(sourcePart, "Direction", DEFAULT_DIR_LINE)
    if lineDir.Magnitude < 0.001 then
        lineDir = DEFAULT_DIR_LINE
    end
    lineDir = lineDir.Unit
    local length = Helpers.attr(sourcePart, "Length", 50)

    -- Per-piece Z rotation, in the surface frame.
    local rotRange = Helpers.range(sourcePart, "Rotation", -180, 180)

    -- Path_Curve baked into a 64-sample table for the Module; linear without one.
    local pathCurveBuf = sourcePart:GetAttribute("Path_Curve")
    local curvePoints = pathCurveBuf and CurveSampling.deserializeForgeCurve(pathCurveBuf)
    local pathLookup = table.create(64)
    for i = 1, 64 do
        local t = (i - 1) / 63
        if curvePoints and #curvePoints >= 4 then
            pathLookup[i] = math.clamp(CurveSampling.evalForgeAlpha(curvePoints, t), 0, 1)
        else
            pathLookup[i] = t
        end
    end

    local scaleStart = Helpers.attr(sourcePart, "Scale_Start", 1)
    local scaleEnd = Helpers.attr(sourcePart, "Scale_End", scaleStart)
    local scaleRamps = scaleStart ~= scaleEnd

    local rayDir = Vector3.new(0, -50, 0)
    local rayColGroup, filterTag, filterType = "Default", "", "Exclude"
    local ignoreWater, ignoreCanCollide = true, false
    if sourceAtt then
        rayDir = _vec3Attr(sourceAtt, "RayDirection", rayDir)
        rayColGroup = Helpers.attr(sourceAtt, "RayCollisionGroup", rayColGroup)
        filterTag = Helpers.attr(sourceAtt, "FilterTag", filterTag)
        filterType = Helpers.attr(sourceAtt, "FilterType", filterType)
        local iw = Helpers.attr(sourceAtt, "IgnoreWater", true)
        ignoreWater = iw == nil and true or iw
        ignoreCanCollide = Helpers.attr(sourceAtt, "IgnoreCanCollide", false) == true
    end

    -- OnEmit: emission time from _lineEmissionStart, per-spawn raycast, surface-aligned
    -- Teleport with Z rotation, the hit surface's look, optional scale ramp.
    local emitCfg = EventsSchema.ensureEvent(clone, "OnEmit")
    if emitCfg then
        emitCfg:SetAttribute("Enabled", true)
        emitCfg:SetAttribute("ScriptEnabled", true)
        emitCfg:SetAttribute("ChainDepthLimit", 4)
        local existing = emitCfg:FindFirstChild("Module")
        if existing then
            existing:Destroy()
        end
        local module = Instance.new("ModuleScript")
        module.Name = "Module"
        module.Source = ShockwaveModules.buildLineOnEmit({
            lineDir = lineDir,
            lineLength = length,
            duration = duration,
            rotationMin = rotRange.Min,
            rotationMax = rotRange.Max,
            scaleStart = scaleStart,
            scaleEnd = scaleEnd,
            scaleRamps = scaleRamps,
            rayDir = rayDir,
            rayColGroup = rayColGroup,
            filterTag = filterTag,
            filterType = filterType,
            ignoreWater = ignoreWater,
            ignoreCanCollide = ignoreCanCollide,
            meanHeight = meanH,
            meanLength = meanL,
            pathLookup = pathLookup
        })
        module.Parent = emitCfg
    end

    if rateStart ~= rateEnd then
        report.warnings[#report.warnings + 1] = string.format(
            "Line '%s'  -  Rate_Start/End ramping collapsed to average %g/s; per-frame Rate not supported in Part-Icles scalar Rate.",
            sourcePart.Name,
            rate
        )
    end
    if sourcePart:GetAttribute("SyncPosition") == true then
        report.warnings[#report.warnings + 1] = string.format(
            "Line '%s'  -  SyncPosition (caster-follow per-spawn) not auto-wired. Set Link manually if caster needs to drag the line.",
            sourcePart.Name
        )
    end

    Helpers.wireEmitTarget(
        ctx,
        clone,
        sourcePart,
        report,
        "EmitOnFinish",
        "OnDeath",
        "_OnDeath_EmitTargets",
        "Line '" .. sourcePart.Name .. "'"
    )
end

-- Debris: a ballistic launch under gravity, with OnHit bounce and tumble.
local function _convertDebris(ctx, clone, sourcePart, report, lifetime, lifetimeMean, sourceAtt)
    local TR = ctx.TypeRegistry
    local amount = Helpers.range(sourcePart, "Amount", 5, 10)
    local emitCount = math.max(1, math.floor((amount.Min + amount.Max) * 0.5))
    clone:SetAttribute("EmitCount", emitCount)
    clone:SetAttribute("EmitDelay", Helpers.attr(sourcePart, "EmitDelay", 0))
    clone:SetAttribute("EmitDuration", Helpers.attr(sourcePart, "EmitDuration", 0))

    -- Forge launches at LinearMagnitude / Airtime plus an upward kick of g x Airtime / 2,
    -- so a piece lands at origin + dir x LinearMagnitude; the kick folds into the speed,
    -- sqrt(launch^2 + kick^2).
    local linmag = Helpers.range(sourcePart, "LinearMagnitude", 15, 25)
    local airtime = Helpers.range(sourcePart, "Airtime", 0.5, 0.5)
    local airMean = math.max((airtime.Min + airtime.Max) * 0.5, 0.05)
    local launchMin = linmag.Min / airMean
    local launchMax = linmag.Max / airMean
    local boostY = workspace.Gravity * airMean * 0.5
    local speedMin = math.sqrt(launchMin * launchMin + boostY * boostY)
    local speedMax = math.sqrt(launchMax * launchMax + boostY * boostY)
    TR.write(clone, "Speed", Helpers.seq2(speedMin, speedMax))

    -- Forge picks the direction inside the MinDirection..MaxDirection box; the cone's
    -- half-angle is the box's largest sideways extent against its vertical one.
    local minDir = _vec3Attr(sourcePart, "MinDirection", DEFAULT_MIN_DIR)
    local maxDir = _vec3Attr(sourcePart, "MaxDirection", DEFAULT_MAX_DIR)
    local horiz = math.max(math.abs(minDir.X), math.abs(maxDir.X), math.abs(minDir.Z), math.abs(maxDir.Z))
    local vert = math.max(math.abs(minDir.Y), math.abs(maxDir.Y), 1e-3)
    local baseSpread = math.deg(math.atan2(horiz, vert))
    -- The kick tilts launches upward; widening the cone by that tilt keeps the ground
    -- reach.
    local boostTilt = math.deg(math.atan2(boostY, math.max(launchMax, 0.01)))
    local spread = math.clamp(baseSpread + boostTilt, 0, 180)
    TR.write(clone, "SpreadAngle", Vector2.new(spread, spread))

    TR.write(clone, "Acceleration", Vector3.new(0, -workspace.Gravity, 0))

    -- Bounce takes Elasticity and Friction from CustomPhysicalProperties when authored,
    -- as Forge's physics step would.
    local hitCfg = EventsSchema.ensureEvent(clone, "OnHit")
    if hitCfg then
        local cpp = sourcePart.CustomPhysicalProperties
        local bounciness, friction = 0.3, 0.6
        if cpp then
            bounciness = math.clamp(cpp.Elasticity, 0, 1)
            friction = math.clamp(cpp.Friction, 0, 1)
        end
        hitCfg:SetAttribute("Enabled", true)
        hitCfg:SetAttribute("Collision", "Bounce")
        hitCfg:SetAttribute("Bounciness", bounciness)
        hitCfg:SetAttribute("Friction", friction)
        hitCfg:SetAttribute("Spin", 0.5)
    end

    -- EmitOnFinish fires on death, EmitOnImpact on a bounce hit.
    local debrisLabel = "Debris '" .. sourcePart.Name .. "'"
    Helpers.wireEmitTarget(
        ctx,
        clone,
        sourcePart,
        report,
        "EmitOnFinish",
        "OnDeath",
        "_OnDeath_EmitTargets",
        debrisLabel
    )
    Helpers.wireEmitTarget(ctx, clone, sourcePart, report, "EmitOnImpact", "OnHit", "_OnHit_EmitTargets", debrisLabel)

    -- Forge spins each piece by a random unit vector x AngularMagnitude. Three
    -- independent axes sum to about sqrt(3) times one, so each axis is scaled by
    -- 1/sqrt(3) (0.577); x60 is a hand-tuned rate for pieces about a stud across.
    local angmag = Helpers.range(sourcePart, "AngularMagnitude", 5, 15)
    if angmag.Max > 0 then
        local rateDeg = math.abs(angmag.Max) * 60 * 0.577
        TR.write(clone, "RotMode", "Speed")
        local rotSpeedSeq = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0, rateDeg),
            NumberSequenceKeypoint.new(1, 0, rateDeg)
        })
        TR.write(clone, "RotSpeedX", rotSpeedSeq)
        TR.write(clone, "RotSpeedY", rotSpeedSeq)
        TR.write(clone, "RotSpeedZ", rotSpeedSeq)
        TR.write(clone, "RotX", NumberRange.new(0, 360))
        TR.write(clone, "RotY", NumberRange.new(0, 360))
        TR.write(clone, "RotZ", NumberRange.new(0, 360))
    end

    -- Debris has one Size_Duration and Transparency_Duration: the end ramp only, full
    -- size at spawn.
    local sizeDur = Helpers.attr(sourcePart, "Size_Duration", 0.5)
    local scaleEndV = _vec3Attr(sourcePart, "SizeScaleEnd", Vector3.zero)
    _writeSizeGraphs(ctx, clone, sourcePart, lifetimeMean, 1, scaleEndV.X, 0, sizeDur, 1, 1)
    _writeTransparency(ctx, clone, sourcePart, lifetimeMean, 1)

    -- InheritanceEnabled (default true): OnEmit gives each piece the colour, material and
    -- transparency of a random part nearby.
    local inheritEnabled = Helpers.attr(sourcePart, "InheritanceEnabled", true) == true
    if inheritEnabled then
        local inheritRadius = Helpers.attr(sourcePart, "InheritanceRadius", 5)
        local inheritMaxResults = Helpers.attr(sourcePart, "InheritanceMaxResults", 5)
        local rayColGroup, filterTag, filterType = "Default", "", "Exclude"
        local ignoreCanCollide = false
        if sourceAtt then
            rayColGroup = Helpers.attr(sourceAtt, "RayCollisionGroup", rayColGroup)
            filterTag = Helpers.attr(sourceAtt, "FilterTag", filterTag)
            filterType = Helpers.attr(sourceAtt, "FilterType", filterType)
            ignoreCanCollide = Helpers.attr(sourceAtt, "IgnoreCanCollide", false) == true
        end
        local emitCfg = EventsSchema.ensureEvent(clone, "OnEmit")
        if emitCfg then
            emitCfg:SetAttribute("Enabled", true)
            emitCfg:SetAttribute("ScriptEnabled", true)
            emitCfg:SetAttribute("ChainDepthLimit", 4)
            local existing = emitCfg:FindFirstChild("Module")
            if existing then
                existing:Destroy()
            end
            local module = Instance.new("ModuleScript")
            module.Name = "Module"
            module.Source = ShockwaveModules.buildDebrisInheritanceOnEmit({
                inheritanceRadius = inheritRadius,
                inheritanceMaxResults = inheritMaxResults,
                rayColGroup = rayColGroup,
                filterTag = filterTag,
                filterType = filterType,
                ignoreCanCollide = ignoreCanCollide
            })
            module.Parent = emitCfg
        end
    end

    if typeof(sourcePart:GetAttribute("Amount")) == "NumberRange" then
        report.warnings[#report.warnings + 1] = string.format(
            "Debris '%s'  -  Amount range collapsed to %d (Part-Icles EmitCount is scalar).",
            sourcePart.Name,
            emitCount
        )
    end
end

-- The nearest Attachment ancestor, which holds the ray settings, when the caller passes
-- none.
local function _findShockwaveAttachment(part)
    local p = part and part.Parent
    while p do
        if p:IsA("Attachment") then
            return p
        end
        p = p.Parent
    end
    return nil
end

-- Forge layout: Attachment[Shockwave] > Folder/Model[Ring(s) | Line(s) | Debris] > Part,
-- or the Part directly under the attachment. Returns the Part and its *_container kind.
local _SHOCKWAVE_TYPE_LOCAL = {
    Ring = "shockwave_ring_container",
    Rings = "shockwave_ring_container",
    Line = "shockwave_line_container",
    Lines = "shockwave_line_container",
    Debris = "shockwave_debris_container"
}
local function _findShockwavePartInAttachmentLocal(att)
    local kindFromAtt = _SHOCKWAVE_TYPE_LOCAL[att.Name]
    for _, child in ipairs(att:GetChildren()) do
        if child:IsA("Folder") or child:IsA("Model") then
            local kindFromFolder = _SHOCKWAVE_TYPE_LOCAL[child.Name]
            for _, grandchild in ipairs(child:GetChildren()) do
                if grandchild:IsA("BasePart") then
                    return grandchild, kindFromFolder or kindFromAtt
                end
            end
        end
        if child:IsA("BasePart") then
            return child, kindFromAtt
        end
    end
    return nil, kindFromAtt
end

-- Replaces a cloned Shockwave Attachment (and its Forge folder) with the emitter, under
-- the attachment's parent.
function ShockwaveConverter.rewriteShockwave(ctx, sourceAtt, kind, report)
    local container = sourceAtt.Parent or workspace
    local sourcePart, containerKind = _findShockwavePartInAttachmentLocal(sourceAtt)
    if not sourcePart or not containerKind then
        report.warnings[#report.warnings + 1] = string.format(
            "Shockwave attachment '%s'  -  no visual Part found inside; skipped.",
            sourceAtt:GetFullName()
        )
        report.skippedCount += 1
        sourceAtt:Destroy()
        return
    end
    kind = kind or containerKind
    ShockwaveConverter.convertShockwavePart(ctx, sourcePart, container, report, kind, sourceAtt)
    sourceAtt:Destroy()
end

function ShockwaveConverter.convertShockwavePart(ctx, sourcePart, container, report, kind, sourceAtt)
    if not sourcePart or not sourcePart:IsA("BasePart") then
        report.warnings[#report.warnings + 1] = "Shockwave source is not a BasePart; skipped."
        report.skippedCount += 1
        return
    end

    sourceAtt = sourceAtt or _findShockwaveAttachment(sourcePart)

    local clone = _cloneAndTransform(ctx, sourcePart, container)

    -- Forge's default lifetime is 2 to 3 for all three.
    local lifetime = Helpers.range(sourcePart, "Lifetime", 2, 3)
    ctx.TypeRegistry.write(clone, "Lifetime", lifetime)
    local lifetimeMean = math.max((lifetime.Min + lifetime.Max) * 0.5, 1e-3)

    if kind == "shockwave_ring_container" then
        _convertRing(ctx, clone, sourcePart, report, lifetime, lifetimeMean, sourceAtt)
    elseif kind == "shockwave_line_container" then
        _convertLine(ctx, clone, sourcePart, report, lifetime, lifetimeMean, sourceAtt)
    else
        _convertDebris(ctx, clone, sourcePart, report, lifetime, lifetimeMean, sourceAtt)
    end

    local baseKind = kind:gsub("_container$", "")
    report.approxCount += 1
    report.mappedTypes[baseKind] = (report.mappedTypes[baseKind] or 0) + 1
end

-- A selected Rings / Lines / Debris container converts its first Part only.
function ShockwaveConverter.convertShockwaveContainer(ctx, sourceModel, container, report, kind, sourceAtt)
    local first
    for _, c in ipairs(sourceModel:GetChildren()) do
        if c:IsA("BasePart") then
            first = c
            break
        end
    end
    if not first then
        report.warnings[#report.warnings + 1] = "Shockwave container '"
            .. sourceModel:GetFullName()
            .. "' has no Part children; skipped."
        report.skippedCount += 1
        return
    end
    ShockwaveConverter.convertShockwavePart(ctx, first, container, report, kind, sourceAtt)
end

return ShockwaveConverter
