--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    The selection's optimization score, 0 (ideal) to 100 (very heavy): the cost of every instance
    alive at once, summed, over MAX_COST.
    Each item has a base cost per live instance (getBaseCost: a native PE 2.0 plus 0.02 a particle,
    a mesh 0.5, a light 0.8 and x2.5 with Shadows, a Highlight 1.5, ...) times its multipliers
    (getItemMult: CastShadow x2, transparency x1.3, flipbook frames, un-pooled continuous emits
    x1.25). Nested part-icles multiply through their parents. Enabled emits Rate x average life at
    once, a burst EmitCount; EmitDuration caps the window and PartLife lengthens it.
    MAX_COST = 600: 40 meshes and 150 light PEs score about 25-35 (green), 250 PEs at Rate 20 and
    Life 2 about 85-100 (red).
]]

local TypeRegistry = require(script.Parent.Part.TypeRegistry)

local OptCalc = {}

local MAX_COST = 600
local GREEN = Color3.fromRGB(139, 195, 74)
local YELLOW = Color3.fromRGB(255, 193, 7)
local RED = Color3.fromRGB(244, 67, 54)

function OptCalc.getColor(score)
    if score <= 30 then
        return GREEN
    elseif score <= 60 then
        return YELLOW
    else
        return RED
    end
end

local function maxOf(v, default)
    if typeof(v) == "NumberRange" then
        return v.Max
    end
    if typeof(v) == "string" then
        local best = nil
        for token in v:gmatch("[%d%.]+") do
            local n = tonumber(token)
            if n and (not best or n > best) then
                best = n
            end
        end
        if best then
            return best
        end
    end
    return typeof(v) == "number" and v or default
end

-- Raw ParticleEmitter: 2.0 per instance + 0.02 per particle (burst + continuous window).
local function peCost(pe)
    local avgLife = (pe.Lifetime.Min + pe.Lifetime.Max) / 2
    local burst = math.max(0, pe:GetAttribute("EmitCount") or 1)
    local duration = maxOf(pe:GetAttribute("EmitDuration"), 0)
    local continuous = 0
    if pe.Enabled then
        continuous = pe.Rate * avgLife
    elseif duration > 0 then
        continuous = pe.Rate * math.min(avgLife, duration)
    end
    return 2.0 + (burst + continuous) * 0.02
end

-- Raw Trail: segment shader + per-frame draw, weighted by Lifetime (strip retention) and
-- the active window.
local function trailCost(trail)
    local life = (typeof(trail.Lifetime) == "number" and trail.Lifetime) or 0.5
    local duration = maxOf(trail:GetAttribute("EmitDuration"), 0)
    local activeFactor = (duration > 0) and math.min(duration, 5) or 1
    return 1.5 + life * activeFactor * 0.4
end

-- Raw Beam: 0.5 + segments/20.
local function beamCost(beam)
    return 0.5 + (beam.Segments or 10) / 20
end

local function getBaseCost(item, config, rt)
    -- A Force is a few sums per frame; a Reactor costs nothing until it is pushed.
    if item:GetAttribute("IsForce") or item:GetAttribute("IsReactor") then
        return 0.05
    elseif item:IsA("Model") then
        local partCount = 0
        if rt then
            for _, d in ipairs(rt:GetDescendants()) do
                if d:IsA("BasePart") then
                    partCount += 1
                end
            end
        end
        return 0.5 * math.max(1, partCount)
    elseif item:GetAttribute("IsMatte") then
        -- One more picture of its shapes each frame; the shapes are costed as the meshes
        -- they are.
        return 0.5
    elseif item:GetAttribute("IsContainer") then
        -- A few property writes per driven emitter per frame; the emitters' particles are
        -- the engine's.
        local emitterCount = 0
        if rt then
            for _, d in ipairs(rt:GetDescendants()) do
                if d:IsA("ParticleEmitter") then
                    emitterCount += 1
                end
            end
        end
        return 0.1 * math.max(1, emitterCount)
    elseif item:IsA("Attachment") then
        return 0.3
    elseif item:IsA("Beam") then
        local segs = config:GetAttribute("Segments")
        local avgSeg = 10
        if typeof(segs) == "NumberSequence" and #segs.Keypoints > 0 then
            avgSeg = segs.Keypoints[1].Value
        end
        return 0.5 + avgSeg / 20
    elseif item:IsA("Light") then
        -- Per-light rendering cost; shadow-casting lights render their own maps.
        local shadows = (rt and rt:IsA("Light") and rt.Shadows) or item.Shadows
        return 0.8 * (shadows and 2.5 or 1)
    elseif item:IsA("Highlight") then
        -- Post-process outline pass; the engine hard-caps 31 concurrent Highlights.
        return 1.5
    elseif item:IsA("Sound") then
        -- One Sound instance per emit; mixing cost only.
        return 0.1
    elseif item:IsA("BlurEffect") or item:IsA("BloomEffect") or item:IsA("ColorCorrectionEffect") then
        return 1.0
    elseif item:IsA("Atmosphere") then
        return 0.5
    elseif item:IsA("ImageLabel") then
        return 0.3
    elseif item:IsA("Trail") then
        -- TrailEmitter: strip retention scales with trail Lifetime.
        local life =
            maxOf(config:GetAttribute("TEmitTrailLife") or config:GetAttribute("Lifetime") or item.Lifetime, 0.5)
        return 1.2 + life * 0.4
    elseif item:GetAttribute("IsLightning") then
        -- One anchored copy per segment, plus forks. Geometry re-rolls at JitterRate Hz
        -- dominate (normalized at the 15 Hz default); scroll modes also rewrite every
        -- frame.
        local segs = maxOf(config:GetAttribute("SegmentCount"), 12)
        local fc = maxOf(config:GetAttribute("ForkChance"), 0)
        local fd = math.min(maxOf(config:GetAttribute("ForkDepth"), 0), 2)
        local fs = maxOf(config:GetAttribute("ForkLengthScale"), 0.4)
        local effSegs = segs + segs * fc * fs * fd * 4
        local jitterHz = maxOf(config:GetAttribute("JitterRate"), 15)
        local jitterMult = 0.6 + math.min(jitterHz, 60) / 15 * 0.4
        local scrollMult = (config:GetAttribute("ShapeMode") or "Jitter") ~= "Jitter" and 1.3 or 1
        return 0.4 * math.max(1, effSegs) * jitterMult * scrollMult
    elseif item:GetAttribute("IsCameraShake") then
        -- Six noise samples + one shared camera write per frame; no instances.
        return 0.2
    elseif item:GetAttribute("IsRocks") then
        -- Edit: set trajectories, idle once rested. Running: native rigid bodies that
        -- sleep when settled.
        local maxChunks = maxOf(config:GetAttribute("ChunkCount"), 10)
        return 0.4 * math.max(1, maxChunks)
    elseif item:GetAttribute("IsRope") then
        -- Verlet substeps + Stiffness relaxation iterations over SegmentCount points.
        local maxSegs = maxOf(config:GetAttribute("SegmentCount"), 12)
        local stiffness = config:GetAttribute("Stiffness") or 4
        return 0.4 * math.max(1, maxSegs) * (1 + stiffness / 10)
    elseif item:GetAttribute("IsDistortion") then
        -- One shared screen canvas, its vertex grid rewritten per frame: Resolution^2
        -- against the 24 default.
        local resolution = config:GetAttribute("Resolution") or 24
        local gridScale = math.clamp((resolution / 24) ^ 2, 0.25, 16)
        return 1.2 * gridScale
    end
    return 0.5
end

-- Instances alive at once, capped by EmitDuration. At least 1 for an active item; 0 for
-- an idle one (EmitCount 0, not Enabled, no duration), so an idle place raises no
-- warning.
local function getSimultaneous(item, config)
    local rawEmitCount = item:GetAttribute("EmitCount") or 0
    local rate = config:GetAttribute("Rate") or 10
    local lifetime
    if item:IsA("Beam") then
        lifetime = config:GetAttribute("BeamLifetime") or NumberRange.new(1)
    else
        lifetime = config:GetAttribute("Lifetime") or NumberRange.new(1)
    end
    local avgLife = if typeof(lifetime) == "NumberRange" then (lifetime.Min + lifetime.Max) / 2 else 1
    -- Linger (PartLife) keeps the visual alive past its sim life.
    local partLife = config:GetAttribute("PartLife")
    if typeof(partLife) == "number" and partLife > 0 then
        avgLife = avgLife + partLife
    end

    local enabled = config:GetAttribute("Enabled")
    local emitDuration = item:GetAttribute("EmitDuration") or 0
    if typeof(emitDuration) == "string" then
        emitDuration = tonumber(emitDuration:match("[%d%.]+")) or 0
    end

    -- Animate mode uses AnimateLoop attribute, not config.Enabled.
    local emissionMode = item:GetAttribute("EmissionMode")
    local animateActive = emissionMode == "Animate" and item:GetAttribute("AnimateLoop") == true
    if animateActive then
        return 1
    end

    if rawEmitCount == 0 and not enabled and emitDuration == 0 then
        return 0
    end

    -- EmitCount is the first burst only: the continuous part is Rate x average life, not
    -- times EmitCount.
    local emitCount = math.max(0, rawEmitCount)
    if enabled then
        return emitCount + rate * avgLife
    elseif emitDuration > 0 then
        local effectiveLife = math.min(avgLife, emitDuration)
        return emitCount + rate * effectiveLife
    else
        return math.max(1, emitCount)
    end
end

-- TotalKeyFrames x CastShadow x Transparency x Flipbook x churn, for top-level and nested
-- items alike (a nested shadow-casting light is costed on its own).
local function getItemMult(item, config, rt)
    local tkf = config:GetAttribute("TotalKeyFrames") or 100
    -- Beams update continuously, so TotalKeyFrames does not multiply their cost.
    local tkfMult
    if
        item:IsA("Beam")
        or item:GetAttribute("IsLightning")
        or item:GetAttribute("IsCameraShake")
        or item:GetAttribute("IsRocks")
        or item:GetAttribute("IsRope")
        or item:GetAttribute("IsDistortion")
        or item:GetAttribute("IsContainer")
        or item:GetAttribute("IsMatte")
        or item:GetAttribute("IsForce")
        or item:GetAttribute("IsReactor")
    then
        -- Simulated per frame, not per keyframe.
        tkfMult = 1
    else
        -- The closed-form Part path skips per-step work; the per-step branches
        -- (VelocityVectored, RotMode Speed, Drag, Rotating displacement, Model) scale
        -- with TotalKeyFrames. The attributes guess which runs.
        local perStep = item:IsA("Model")
        if not perStep then
            local drag = config:GetAttribute("Drag")
            if typeof(drag) == "number" and drag > 0 then
                perStep = true
            end
        end
        if not perStep and config:GetAttribute("RotMode") == "Speed" then
            perStep = true
        end
        if not perStep and config:GetAttribute("DirMode") == "Local" then
            perStep = true
        end
        -- PartConstants.TURNING_DISPLACEMENT: a displacement that turns is stepped
        -- keyframe by keyframe.
        if not perStep and config:GetAttribute("DisplacementMode") == "Rotating" then
            perStep = true
        end
        if perStep then
            tkfMult = math.max(1, tkf / 100)
        else
            tkfMult = math.max(1, math.sqrt(tkf / 100))
        end
    end
    local shadowMult = (rt and rt:IsA("BasePart") and rt.CastShadow) and 2.0 or 1
    -- Any keypoint under 0.95 transparency makes the engine depth-sort.
    local transMult = 1
    local trans = config:GetAttribute("Transparency")
    if typeof(trans) == "NumberSequence" then
        for _, kp in ipairs(trans.Keypoints) do
            if kp.Value < 0.95 then
                transMult = 1.3
                break
            end
        end
    end
    -- Flipbook cost: scaled by frame count (MeshFlipbooks, MeshFrames + BeamFlipbooks)
    local flipFrames = 0
    local mf = item:FindFirstChild("MeshFlipbooks")
    local bf = item:FindFirstChild("BeamFlipbooks")
    if mf then
        -- Decal layers keep one sub-folder per flipbook; every frame in the tree costs
        -- the same.
        local frameCount = 0
        for _, child in ipairs(mf:GetDescendants()) do
            if child:IsA("Decal") or child:IsA("Texture") then
                frameCount += 1
            end
        end
        flipFrames = math.max(flipFrames, frameCount)
    end
    local meshFramesFolder = item:FindFirstChild("MeshFrames")
    if meshFramesFolder then
        local frameCount = 0
        for _, child in ipairs(meshFramesFolder:GetChildren()) do
            if child:IsA("MeshPart") then
                frameCount += 1
            end
        end
        flipFrames = math.max(flipFrames, frameCount)
    end
    if bf then
        flipFrames = math.max(flipFrames, #bf:GetChildren())
    end
    local flipMult = (flipFrames > 0) and (1 + math.min(flipFrames, 64) * 0.01) or 1
    -- Continuous un-pooled emitters pay a clone and destroy per emit. Pool is read from
    -- the attribute alone, so a type whose Pool is on without it (Rocks) counts as
    -- un-pooled.
    local churnMult = 1
    local emitDur = item:GetAttribute("EmitDuration") or 0
    if typeof(emitDur) == "string" then
        emitDur = tonumber(emitDur:match("[%d%.]+")) or 0
    end
    if (config:GetAttribute("Enabled") == true or emitDur > 0) and config:GetAttribute("Pool") ~= true then
        churnMult = 1.25
    end
    return tkfMult * shadowMult * transMult * flipMult * churnMult
end

-- Native PEs / Trails / Beams authored inside a RenderTemplate render once per emitted
-- instance. Natives under a nested Transformed item belong to that item (its own
-- nestedCostFor pass).
local function nativeCostFor(rt)
    local cost = 0
    if not rt then
        return cost
    end
    for _, d in ipairs(rt:GetDescendants()) do
        local owned = true
        local cur = d.Parent
        while cur and cur ~= rt do
            if cur:GetAttribute("Transformed") then
                owned = false
                break
            end
            cur = cur.Parent
        end
        if owned and not d:GetAttribute("Transformed") then
            if d:IsA("ParticleEmitter") then
                cost += peCost(d)
            elseif d:IsA("Trail") then
                cost += trailCost(d)
            elseif d:IsA("Beam") then
                cost += beamCost(d)
            end
        end
    end
    return cost
end

-- True only when no other Transformed item sits between `d` and `parentRT`.
local function isDirectNestedChild(d, parentRT)
    local p = d.Parent
    while p and p ~= parentRT do
        if p:GetAttribute("Transformed") then
            return false
        end
        p = p.Parent
    end
    return p == parentRT
end

-- Nested cost multiplies through each level (parent x child x grandchild). lightFanOut:
-- Lightning and Rope copy a nested PointLight onto every segment, so it multiplies by the
-- segment count.
local function nestedCostFor(rt, visited, lightFanOut)
    local cost = 0
    if not rt then
        return cost
    end
    for _, d in ipairs(rt:GetDescendants()) do
        if d:GetAttribute("Transformed") and not visited[d] and isDirectNestedChild(d, rt) then
            visited[d] = true
            local childConfig = TypeRegistry.getConfig(d)
            if childConfig then
                local childRt = d:FindFirstChild("RenderTemplate")
                local childSimul = getSimultaneous(d, childConfig)
                local childBase = getBaseCost(d, childConfig, childRt)
                local childMult = getItemMult(d, childConfig, childRt)
                local fan = (lightFanOut and d:IsA("Light")) and lightFanOut or 1
                local childFanOut
                if d:GetAttribute("IsLightning") or d:GetAttribute("IsRope") then
                    childFanOut = maxOf(childConfig:GetAttribute("SegmentCount"), 12)
                end
                cost += childSimul * fan * (childBase * childMult + nestedCostFor(childRt, visited, childFanOut))
            end
        end
    end
    return cost
end

function OptCalc.computeScore(transformed, pes, trails, beamNatives)
    local totalCost = 0
    local highlightSimul = 0

    -- Items nested in another's RenderTemplate are counted in its nestCost, not again.
    local nestedSet = {}
    for _, item in ipairs(transformed) do
        local rt = item:FindFirstChild("RenderTemplate")
        if rt then
            for _, d in ipairs(rt:GetDescendants()) do
                if d:GetAttribute("Transformed") then
                    nestedSet[d] = true
                end
            end
        end
    end

    for _, item in ipairs(transformed) do
        if nestedSet[item] then
            continue
        end
        local config = TypeRegistry.getConfig(item)
        if not config then
            continue
        end

        local simultaneous = getSimultaneous(item, config)
        local rt = item:FindFirstChild("RenderTemplate")
        local baseCost = getBaseCost(item, config, rt)

        local lightFanOut
        if item:GetAttribute("IsLightning") or item:GetAttribute("IsRope") then
            lightFanOut = maxOf(config:GetAttribute("SegmentCount"), 12)
        end
        local nestCost = nestedCostFor(rt, {}, lightFanOut)
        local nativeCost = nativeCostFor(rt)

        if item:GetAttribute("IsDistortion") then
            -- One shared glass plane (baseCost) plus a per-contribution field evaluation;
            -- the plane's own Transparency graph is strength, not alpha sorting, so no
            -- item multipliers apply.
            totalCost += baseCost + math.min(simultaneous, 64) * 0.6
        else
            -- Parent multipliers apply to its own baseCost; nestCost is already
            -- pre-multiplied above.
            local itemMult = getItemMult(item, config, rt)
            totalCost += simultaneous * (baseCost * itemMult + nestCost + nativeCost)
        end
        if item:IsA("Highlight") then
            highlightSimul += simultaneous
        end
    end
    -- The engine renders at most 31 Highlights; anything past that is dropped, so it is a
    -- hard cliff.
    if highlightSimul > 31 then
        totalCost += (highlightSimul - 31) * 5
    end

    -- Native ParticleEmitters: disabled one-shots emit just `EmitCount` particles; only
    -- the duration window or `pe.Enabled` continuous mode adds Rate × Lifetime.
    for _, pe in ipairs(pes) do
        totalCost += peCost(pe)
    end

    -- Native Trails: a strip while Enabled, weighted by Lifetime and EmitDuration.
    if trails then
        for _, trail in ipairs(trails) do
            totalCost += trailCost(trail)
        end
    end
    -- Native Beams selected directly (BeamNative).
    for _, beam in ipairs(beamNatives or {}) do
        totalCost += beamCost(beam)
    end

    if totalCost == 0 then
        return -1
    end
    return math.clamp(math.floor(totalCost / MAX_COST * 100 + 0.5), 0, 100)
end

return OptCalc
