--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Helpers: shared utilities of the Forge converter. Reads and writes instances only.

    API:
      TAGS, classify(inst) -> kind or nil, isStaticSpin(model), uniqueChildName(container, name)
      attr, range, readDuration  attribute readers with defaults
      seq2, lateRampSeq, earlyRampSeq, threeStageSeq, colorSeq2, clampColor, applyTransparencyScale
      closestEmissionDirection, eulerDegYXZ, axisAngle, tweenableEulerDeg
      deserializeFlipbook(data) -> asset ids
      clearPartIclesMarkers, stripOwnForge, stripAllForge, stripPreservingNestedEmit
      wireEmitTarget(ctx, clone, source, report, srcChildName, eventName, outFolderName, srcLabel) -> armed
]]

local CollectionService = game:GetService("CollectionService")

local EventsSchema = require(script.Parent.Parent.Part.EventsSchema)
local AtRest = require(script.Parent.Parent.Part.AtRest)

local Helpers = {}

-- Forge's CollectionService tag names.
Helpers.TAGS = {
    BEZIER = "BezierParticle",
    LIGHTNING = "LightningBolt",
    SCREENSHAKE = "CameraShake",
    TWEENER = "AttributeTweener",
    SHOCKWAVE = "Shockwave",
    CONSTANT = "ConstantVFX"
}

-- `name`, or `name_2`, `name_3` ... when a sibling already has it.
function Helpers.uniqueChildName(container, name)
    if not container:FindFirstChild(name) then
        return name
    end
    local i = 2
    while container:FindFirstChild(name .. "_" .. i) do
        i += 1
    end
    return name .. "_" .. i
end

-- A Model with no spin, scale change or position sync does nothing when Forge emits it,
-- so it converts as a plain container.
function Helpers.isStaticSpin(model)
    local rotation = model:GetAttribute("SpinRotation")
    local spins = typeof(rotation) == "Vector3" and rotation ~= Vector3.zero
    local scales = Helpers.attr(model, "Scale_Start", 1) ~= 1 or Helpers.attr(model, "Scale_End", 1) ~= 1
    local syncs = model:GetAttribute("SyncPosition") == true
    return not (spins or scales or syncs)
end

-- The converter's effect kind for a Forge instance, or nil when the walker should keep
-- descending.
function Helpers.classify(inst)
    if inst:IsA("ParticleEmitter") then
        return "particle"
    end
    if inst:IsA("Beam") then
        return "beam"
    end
    if inst:IsA("Trail") then
        return "trail"
    end
    if inst:IsA("Sound") then
        return "sound"
    end
    if inst:IsA("Attachment") then
        if CollectionService:HasTag(inst, Helpers.TAGS.BEZIER) then
            return "bezier"
        end
        if CollectionService:HasTag(inst, Helpers.TAGS.SHOCKWAVE) then
            return "shockwave_attachment"
        end
    end
    if CollectionService:HasTag(inst, Helpers.TAGS.LIGHTNING) then
        return inst:IsA("Attachment") and "lightning" or "skip:lightning"
    end
    if CollectionService:HasTag(inst, Helpers.TAGS.SCREENSHAKE) then
        return inst:IsA("RayValue") and "camera_shake" or "skip:camera_shake"
    end
    if CollectionService:HasTag(inst, Helpers.TAGS.TWEENER) then
        return "skip:tweener"
    end
    if inst:IsA("Model") then
        local s = inst:FindFirstChild("Start")
        local e = inst:FindFirstChild("End")
        if s and e and s:IsA("BasePart") and e:IsA("BasePart") then
            return "mesh"
        end
        if inst:GetAttribute("SpinRotation") ~= nil then
            if Helpers.isStaticSpin(inst) then
                return "static_model"
            end
            return "spin"
        end
    end
    if inst:IsA("BasePart") and inst:GetAttribute("PartDistance") ~= nil then
        return "screen"
    end
    return nil
end

function Helpers.attr(inst, name, default)
    local v = inst:GetAttribute(name)
    if v == nil then
        return default
    end
    return v
end

-- Forge NumberRange attributes sometimes come as plain numbers.
function Helpers.range(inst, name, defaultMin, defaultMax)
    local v = inst:GetAttribute(name)
    if typeof(v) == "NumberRange" then
        return v
    end
    if typeof(v) == "number" then
        return NumberRange.new(v)
    end
    return NumberRange.new(defaultMin or 0, defaultMax or defaultMin or 0)
end

function Helpers.seq2(startVal, endVal)
    startVal = startVal or 0
    endVal = endVal or startVal
    return NumberSequence.new({
        NumberSequenceKeypoint.new(0, startVal),
        NumberSequenceKeypoint.new(1, endVal)
    })
end

-- Holds startVal until holdEnd, then ramps to endVal at 1 (Forge's end-of-life fades).
function Helpers.lateRampSeq(startVal, endVal, holdEnd)
    holdEnd = math.clamp(holdEnd, 0, 1)
    if holdEnd <= 0 then
        return Helpers.seq2(startVal, endVal)
    end
    if holdEnd >= 1 then
        return NumberSequence.new(startVal)
    end
    return NumberSequence.new({
        NumberSequenceKeypoint.new(0, startVal),
        NumberSequenceKeypoint.new(holdEnd, startVal),
        NumberSequenceKeypoint.new(1, endVal)
    })
end

-- Forge's beam transparency scale on each keypoint: above 1 moves toward transparent (v +
-- (1 - v) * (s - 1)), below 1 toward opaque (v * s). Returns a new sequence.
function Helpers.applyTransparencyScale(seq, tscale)
    if not seq or math.abs(tscale - 1) < 1e-3 then
        return seq
    end
    local offset = tscale > 1 and (tscale - 1) or (1 - tscale)
    local kps = {}
    for _, kp in ipairs(seq.Keypoints) do
        local v = kp.Value
        local base = tscale > 1 and (1 - v) or -v
        local scaled = math.clamp(v + base * offset, 0, 1)
        kps[#kps + 1] = NumberSequenceKeypoint.new(kp.Time, scaled, kp.Envelope)
    end
    return NumberSequence.new(kps)
end

-- Ramps startVal to endVal by rampEnd, then holds endVal.
function Helpers.earlyRampSeq(startVal, endVal, rampEnd)
    rampEnd = math.clamp(rampEnd, 0, 1)
    if rampEnd <= 0 then
        return NumberSequence.new(endVal)
    end
    if rampEnd >= 1 then
        return Helpers.seq2(startVal, endVal)
    end
    return NumberSequence.new({
        NumberSequenceKeypoint.new(0, startVal),
        NumberSequenceKeypoint.new(rampEnd, endVal),
        NumberSequenceKeypoint.new(1, endVal)
    })
end

-- startVal to midVal by tMid, held until tEndStart, then to endVal at 1.
function Helpers.threeStageSeq(startVal, midVal, endVal, tMid, tEndStart)
    tMid = math.clamp(tMid, 0, 1)
    tEndStart = math.clamp(tEndStart, tMid, 1)
    local kps = { NumberSequenceKeypoint.new(0, startVal) }
    if tMid > 0 and tMid < 1 then
        kps[#kps + 1] = NumberSequenceKeypoint.new(tMid, midVal)
    end
    if tEndStart > tMid and tEndStart < 1 then
        kps[#kps + 1] = NumberSequenceKeypoint.new(tEndStart, midVal)
    end
    kps[#kps + 1] = NumberSequenceKeypoint.new(1, endVal)
    return NumberSequence.new(kps)
end

-- ColorSequenceKeypoint rejects components above 1, which Forge's HDR colours carry.
function Helpers.clampColor(c)
    if typeof(c) ~= "Color3" then
        return Color3.new(1, 1, 1)
    end
    return Color3.new(math.clamp(c.R, 0, 1), math.clamp(c.G, 0, 1), math.clamp(c.B, 0, 1))
end

function Helpers.colorSeq2(startC, endC)
    startC = Helpers.clampColor(startC or Color3.new(1, 1, 1))
    endC = Helpers.clampColor(endC or startC)
    return ColorSequence.new({
        ColorSequenceKeypoint.new(0, startC),
        ColorSequenceKeypoint.new(1, endC)
    })
end

-- Forge EffectDuration (NumberRange) or Duration, as a Lifetime range.
function Helpers.readDuration(model)
    local effDur = model:GetAttribute("EffectDuration")
    if typeof(effDur) == "NumberRange" then
        return effDur
    end
    local legacy = model:GetAttribute("Duration")
    if typeof(legacy) == "number" then
        return NumberRange.new(legacy)
    end
    if typeof(legacy) == "NumberRange" then
        return legacy
    end
    return NumberRange.new(1)
end

-- The NormalId whose axis in sourceCFrame's frame is closest to worldDir.
local _AXIS_TABLE = {
    { Enum.NormalId.Top, Vector3.new(0, 1, 0) },
    { Enum.NormalId.Bottom, Vector3.new(0, -1, 0) },
    { Enum.NormalId.Right, Vector3.new(1, 0, 0) },
    { Enum.NormalId.Left, Vector3.new(-1, 0, 0) },
    { Enum.NormalId.Back, Vector3.new(0, 0, 1) },
    { Enum.NormalId.Front, Vector3.new(0, 0, -1) }
}
function Helpers.closestEmissionDirection(sourceCFrame, worldDir)
    local localDir = sourceCFrame:VectorToObjectSpace(worldDir)
    local best, bestDot = Enum.NormalId.Top, -math.huge
    for _, t in ipairs(_AXIS_TABLE) do
        local d = localDir:Dot(t[2])
        if d > bestDot then
            bestDot = d
            best = t[1]
        end
    end
    return best
end

-- YXZ Euler degrees, which RotOrder Global (Ry * Rx * Rz) composes back. YXZ aliases past
-- 90 degrees on X, which breaks tweening; tweenableEulerDeg avoids that for single-axis
-- turns.
function Helpers.eulerDegYXZ(cf)
    local rx, ry, rz = cf:ToEulerAnglesYXZ()
    return math.deg(rx), math.deg(ry), math.deg(rz)
end

-- Axis and angle in degrees by the trace formula; identity gives ((1, 0, 0), 0).
-- Degenerate at 180 degrees.
function Helpers.axisAngle(rotCF)
    local _, _, _, R00, R01, R02, R10, R11, R12, R20, R21, R22 = rotCF:GetComponents()
    local trace = R00 + R11 + R22
    local cosTheta = math.clamp((trace - 1) * 0.5, -1, 1)
    local angle = math.acos(cosTheta)
    if math.abs(angle) < 1e-6 then
        return Vector3.new(1, 0, 0), 0
    end
    local sinTheta = math.sin(angle)
    if math.abs(sinTheta) > 1e-6 then
        local ax = (R21 - R12) / (2 * sinTheta)
        local ay = (R02 - R20) / (2 * sinTheta)
        local az = (R10 - R01) / (2 * sinTheta)
        local axis = Vector3.new(ax, ay, az)
        if axis.Magnitude > 1e-6 then
            return axis.Unit, math.deg(angle)
        end
    end
    return Vector3.new(1, 0, 0), math.deg(angle)
end

-- Euler degrees that tween linearly from (0, 0, 0): a single-axis turn puts its whole
-- signed angle on that axis; a mixed turn falls back to eulerDegYXZ, which may alias.
function Helpers.tweenableEulerDeg(rotCF)
    local axis, angleDeg = Helpers.axisAngle(rotCF)
    if math.abs(angleDeg) < 1e-3 then
        return 0, 0, 0
    end
    local ax, ay, az = math.abs(axis.X), math.abs(axis.Y), math.abs(axis.Z)
    local PURE_AXIS_TOLERANCE = 0.99
    if ax > PURE_AXIS_TOLERANCE then
        return math.sign(axis.X) * angleDeg, 0, 0
    end
    if ay > PURE_AXIS_TOLERANCE then
        return 0, math.sign(axis.Y) * angleDeg, 0
    end
    if az > PURE_AXIS_TOLERANCE then
        return 0, 0, math.sign(axis.Z) * angleDeg
    end
    return Helpers.eulerDegYXZ(rotCF)
end

-- Forge's FlipbookTextures buffer: one f64 asset id per frame.
function Helpers.deserializeFlipbook(data)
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
    local count = buffer.len(buf) / 8
    if count == 0 then
        return nil
    end
    local ids = {}
    for i = 0, count - 1 do
        table.insert(ids, buffer.readf64(buf, i * 8))
    end
    return ids
end

-- Part-Icles markers the converter writes once; every strip keeps them.
local _PERMANENT_KEEP = {
    _convertedByPartIcles = true,
    _isAnchor = true
}

-- Attributes Transform writes. Stale copies on a Forge source make stripAllForge skip it
-- and Transform return early, leaving an empty wrapper.
local _PARTICLES_MARKERS = {
    "Transformed",
    "Qwinkle",
    "IsEmitter",
    "EmissionMode",
    "AnimateLoop",
    "PreloadTexture",
    "LinkMode",
    "LinkSource"
}

function Helpers.clearPartIclesMarkers(inst)
    for _, name in ipairs(_PARTICLES_MARKERS) do
        inst:SetAttribute(name, nil)
    end
end

-- Clears the attributes and tags of `inst` alone. For containers whose descendants were
-- already converted and carry emit attributes a subtree sweep would remove.
function Helpers.stripOwnForge(inst)
    for name in pairs(inst:GetAttributes()) do
        if not _PERMANENT_KEEP[name] then
            inst:SetAttribute(name, nil)
        end
    end
    for _, tag in ipairs(CollectionService:GetTags(inst)) do
        CollectionService:RemoveTag(inst, tag)
    end
end

-- Clears every attribute and tag under rootInst except Transformed subtrees and
-- _PERMANENT_KEEP. Converters read what they need first; Transform then writes fresh.
-- Returns the counts.
function Helpers.stripAllForge(rootInst)
    local attrsStripped, tagsRemoved = 0, 0
    local function _visit(inst)
        -- A Transformed node and its subtree are Part-Icles content.
        if inst:GetAttribute("Transformed") then
            return
        end
        for name in pairs(inst:GetAttributes()) do
            if not _PERMANENT_KEEP[name] then
                inst:SetAttribute(name, nil)
                attrsStripped += 1
            end
        end
        for _, tag in ipairs(CollectionService:GetTags(inst)) do
            CollectionService:RemoveTag(inst, tag)
            tagsRemoved += 1
        end
        for _, child in ipairs(inst:GetChildren()) do
            _visit(child)
        end
    end
    _visit(rootInst)
    return attrsStripped, tagsRemoved
end

-- stripAllForge for an effect inside a RenderTemplate: keeps EmitCount / EmitDelay /
-- EmitDuration, which EnableEmitSingle reads to switch it on each emit, and turns this
-- copy off (emit-time clones are switched on).
function Helpers.stripPreservingNestedEmit(rootInst)
    local emitCount = rootInst:GetAttribute("EmitCount")
    local emitDelay = rootInst:GetAttribute("EmitDelay")
    local emitDuration = rootInst:GetAttribute("EmitDuration")
    Helpers.stripAllForge(rootInst)
    if emitCount ~= nil then
        rootInst:SetAttribute("EmitCount", emitCount)
    end
    if emitDelay ~= nil then
        rootInst:SetAttribute("EmitDelay", emitDelay)
    end
    if emitDuration ~= nil then
        rootInst:SetAttribute("EmitDuration", emitDuration)
    end
    if rootInst:IsA("Trail") or rootInst:IsA("ParticleEmitter") then
        -- No EmitDuration: the Trail runs for the particle's whole life.
        if rootInst:GetAttribute("EmitDuration") == nil and rootInst:IsA("Trail") then
            rootInst:SetAttribute("EmitDuration", math.huge)
        end
        pcall(function()
            rootInst.Enabled = false
        end)
    end
    -- A Beam or a Light it is or holds goes off too, marked so every emit-time clone has
    -- it on.
    AtRest.silenceHeld(rootInst)
end

-- Converts a Forge EmitOnFinish / EmitOnImpact folder into a hidden Folder on the clone
-- and arms `eventName` with EmitMode AtPosition and EmitTarget at that folder.
-- ctx.walkForgeSubtree comes from init.luau. Returns true when armed.
function Helpers.wireEmitTarget(ctx, clone, sourceContainer, report, srcChildName, eventName, outFolderName, srcLabel)
    local src = sourceContainer:FindFirstChild(srcChildName)
    if not src or #src:GetChildren() == 0 then
        return false
    end
    if not ctx.walkForgeSubtree then
        return false
    end
    local targetFolder = Instance.new("Folder")
    targetFolder.Name = outFolderName
    targetFolder.Parent = clone
    ctx.walkForgeSubtree(src, targetFolder)
    if #targetFolder:GetChildren() == 0 then
        targetFolder:Destroy()
        report.warnings[#report.warnings + 1] = string.format(
            "%s  -  %s folder had %d children but none were convertible to Part-Icles emitters.",
            srcLabel or sourceContainer.Name,
            srcChildName,
            #src:GetChildren()
        )
        return false
    end
    local cfg = EventsSchema.ensureEvent(clone, eventName)
    if not cfg then
        targetFolder:Destroy()
        report.warnings[#report.warnings + 1] = string.format(
            "%s  -  %s present but %s event is invalid for this emitter type.",
            srcLabel or sourceContainer.Name,
            srcChildName,
            eventName
        )
        return false
    end
    cfg:SetAttribute("Enabled", true)
    cfg:SetAttribute("EmitMode", "AtPosition")
    local et = cfg:FindFirstChild("EmitTarget")
    if et and et:IsA("ObjectValue") then
        et.Value = targetFolder
    end
    return true
end

return Helpers
