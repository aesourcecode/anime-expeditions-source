--[[
    Qwinkle's Part-Icles runtime, by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script in this module: free in your own experiences,
    no redistribution, resale or repackaging; monetized experiences credit Qwinkle's Part-Icles.
]]

--[[
    Lightning/Endpoints  -  spawn-shape sampling + live endpoint resolution. Pure pData
    readers/writers; no engine or pool knowledge.
    Origin, in order: an event's origin override, the emitted parent clone of a nested bolt
    (_parentLink), the authored Link by LinkMode (_userLink, through LinkCF.originFrame), the
    source part itself.
]]

local Constants = require(script.Parent.Parent.PartConstants)
local LinkCF = require(script.Parent.Parent.LinkCF)

local Endpoints = {}

-- Resolves a DisplacementMode-framed vector into world space at the current origin. Local =
-- per-bolt rotated frame (origin x RotXYZ); RigidLocal = origin frame only. Any other
-- mode is read as Local, as PartConstants.resolveDisplacement reads it.
local function resolveDispFrame(pData, startCF, vec)
    local mode = pData._dispMode
    if mode == "Global" then
        return vec
    elseif mode == "RigidLocal" then
        return startCF.Rotation:VectorToWorldSpace(vec)
    end
    local frame = pData._originRot and (startCF.Rotation * pData._originRot) or startCF
    return frame:VectorToWorldSpace(vec)
end

-- Samples the spawn Shape once per bolt: local-frame offset (start scatter) and, in
-- Directional mode, the outward normal as the bolt direction (ShapeInOut applied). Stored
-- shape-local; resolveEndpoints re-applies it against the LIVE frame each roll.
function Endpoints.sampleShape(pData, data, item)
    pData._shapeLocalOffset = nil
    pData._shapeDirLocal = nil
    pData._shapeUsesPart = nil
    if not data.UseShape then
        return
    end
    local shapeFunc = Constants.shapeFunctions[data.Shape]
    local shapePart = data.ShapePart
    local shapeSrc = (shapePart and shapePart:IsA("BasePart")) and shapePart
        or (item and item:IsA("BasePart") and item or nil)
    if not shapeFunc or not shapeSrc then
        return
    end
    local offset, _, outwardDir = shapeFunc(shapeSrc, { ShapePartial = data.ShapePartial or 0 })
    pData._shapeLocalOffset = offset
    pData._shapeUsesPart = shapeSrc ~= item and shapeSrc or nil
    -- Radial only when explicitly chosen; Emitter mode keeps the authored Direction +-
    -- Spread.
    if data.ShapeDirection == "Radial" and pData._endpointMode == "Directional" and outwardDir then
        local sio = data.ShapeInOut
        if sio == Enum.ParticleEmitterShapeInOut.Inward then
            outwardDir = -outwardDir
        elseif sio == Enum.ParticleEmitterShapeInOut.InAndOut and math.random() < 0.5 then
            outwardDir = -outwardDir
        end
        pData._shapeDirLocal = outwardDir
    end
end

-- Seek: casts SEEK_RAYS random directions from the origin and keeps one surface hit
-- within _seekRadius at RANDOM (nearest would collapse every bolt onto one object).
-- SeekBias skews the pick toward closer hits: 0 = uniform, 1 = near-always the nearest.
-- No hit: a fallback direction is cached so the bolt arcs into open air at half radius.
-- _seekNewHit flags a fresh acquisition; Lightning/init fires OnHit from it.
local SEEK_RAYS = 8
local function seekScan(pData, startPos)
    local rayFn = pData._seekRayFn
    if not rayFn then
        return
    end
    local radius = pData._seekRadius or 30
    local hits = {}
    for _ = 1, SEEK_RAYS do
        local dir = Vector3.new(math.random() * 2 - 1, math.random() * 2 - 1, math.random() * 2 - 1)
        if dir.Magnitude > 1e-3 then
            local hit = rayFn(startPos, dir.Unit * radius)
            if hit then
                hits[#hits + 1] = { hit = hit, dist = (hit.Position - startPos).Magnitude }
            end
        end
    end
    if #hits > 0 then
        table.sort(hits, function(a, b)
            return a.dist < b.dist
        end)
        -- random^(1+bias*8) compresses toward 0 as bias rises, so nearer hits win more
        -- often.
        local bias = pData._seekBias or 0
        local skew = math.random() ^ (1 + bias * 8)
        local hit = hits[math.clamp(math.floor(skew * #hits) + 1, 1, #hits)].hit
        pData._seekHit = { Position = hit.Position, Normal = hit.Normal, Instance = hit.Instance }
        pData._seekNewHit = true
    else
        pData._seekHit = nil
        local dir = Vector3.new(math.random() * 2 - 1, math.random() * 2 - 1, math.random() * 2 - 1)
        pData._seekFallbackDir = dir.Magnitude > 1e-3 and dir.Unit or Vector3.yAxis
    end
end

-- Advances the glide strike point toward the goal by RetargetSpeed * dt. Returns true
-- when it moved (UpdateLightning re-rolls a frozen-jitter bolt on it).
function Endpoints.glideStep(pData, dt)
    local cur, goal = pData._seekCurrentPos, pData._seekGoalPos
    if (pData._retargetSpeed or 0) <= 0 or not cur or not goal then
        return false
    end
    local delta = goal - cur
    local dist = delta.Magnitude
    if dist <= 1e-3 then
        return false
    end
    local step = pData._retargetSpeed * dt
    pData._seekCurrentPos = step >= dist and goal or cur + delta * (step / dist)
    return true
end

-- Glide arrival check: OnHit holds until the strike point reaches the goal. Instant mode
-- always counts as arrived.
function Endpoints.glideArrived(pData)
    if (pData._retargetSpeed or 0) <= 0 then
        return true
    end
    local cur, goal = pData._seekCurrentPos, pData._seekGoalPos
    if not cur or not goal then
        return true
    end
    return (cur - goal).Magnitude <= 1e-2
end

-- Live endpoint resolution, used at emit AND every jitter roll so moving sources /
-- targets / ShapeParts track. Destroyed instances freeze at their last known pose.
-- Returns (startCF for pivot rotation, startPos, endPos).
function Endpoints.resolveEndpoints(pData)
    local startCF
    local link = pData._parentLink
    if pData._startCFOverride then
        startCF = pData._startCFOverride
    elseif link and link.Parent then
        -- Nested emit: origin rides the emitted parent clone, re-resolved every roll.
        startCF = Constants.resolveLinkCFrame(link)
        if pData._parentOffset then
            startCF = startCF * pData._parentOffset
        end
    else
        local src = pData._sourceItem
        local sourceCF = (src and src.Parent) and src.CFrame or pData._lastStartCF or CFrame.new()
        if pData._userLink then
            startCF = LinkCF.originFrame(pData, pData._userLink, src, sourceCF)
        end
        startCF = startCF or sourceCF
    end
    pData._lastStartCF = startCF

    local startPos = startCF.Position
    local dirFrame = startCF
    if pData._shapeLocalOffset then
        local sp = pData._shapeUsesPart
        local frame = (sp and sp.Parent and sp.CFrame) or startCF
        startPos = (frame * CFrame.new(pData._shapeLocalOffset)).Position
        dirFrame = frame
    end

    -- Spawn Pos offset (even-distribution aware, rolled per bolt). Rotation applies
    -- FIRST: Local offsets live in the per-bolt rotated frame, so Rot-even sweeps + Pos
    -- offsets compose into rings/spirals. PosMode Global = raw world axes.
    local off = pData._originOffset
    if off then
        if pData._originOffsetGlobal then
            startPos = startPos + off
        else
            local frame = pData._originRot and (startCF.Rotation * pData._originRot) or startCF
            startPos = startPos + frame:VectorToWorldSpace(off)
        end
    end

    -- Origin motion: accumulated Speed/Accel drift (world) + PosOffset graphs +
    -- Turbulence wander, the latter two in the DisplacementMode frame. Maintained by
    -- UpdateLightning.
    local motion = pData._motionOffset
    if motion and motion ~= Vector3.zero then
        startPos = startPos + motion
    end
    local disp = pData._dispRaw
    if disp then
        startPos = startPos + resolveDispFrame(pData, startCF, disp)
    end
    local turb = pData._turbRaw
    if turb then
        startPos = startPos + resolveDispFrame(pData, startCF, turb)
    end

    -- Sag droop axis: down in the DisplacementMode frame (world down when Global), per
    -- roll.
    pData._sagDirWorld = resolveDispFrame(pData, startCF, Vector3.yAxis)

    local endPos
    if pData._endpointMode == "Point" then
        local target = pData._target
        if target and target.Parent then
            endPos = Constants.resolveLinkCFrame(target).Position
        else
            endPos = pData._lastEndPos or startPos
        end
        local dvec = endPos - startPos
        if dvec.Magnitude > 1e-4 then
            pData._lastDirWorld = dvec.Unit
        end
    elseif pData._endpointMode == "Seek" then
        -- Scan on first resolve; re-scan every roll when Retarget. An in-flight glide
        -- finishes before the next re-scan.
        local glideBusy = not Endpoints.glideArrived(pData)
        if (pData._seekRetarget and not glideBusy) or (not pData._seekHit and not pData._seekFallbackDir) then
            seekScan(pData, startPos)
        end
        local goal
        if pData._seekHit then
            goal = pData._seekHit.Position
        else
            goal = startPos + pData._seekFallbackDir * ((pData._seekRadius or 30) * 0.5)
        end
        -- RetargetSpeed > 0: the strike point GLIDES toward the goal (UpdateLightning's
        -- glide block); 0 = instant snap. The first acquisition always snaps.
        pData._seekGoalPos = goal
        if (pData._retargetSpeed or 0) <= 0 or not pData._seekCurrentPos then
            pData._seekCurrentPos = goal
        end
        endPos = pData._seekCurrentPos
        local dvec = endPos - startPos
        if dvec.Magnitude > 1e-4 then
            pData._lastDirWorld = dvec.Unit
        end
    else
        local dirVec
        if pData._shapeDirLocal then
            dirVec = dirFrame:VectorToWorldSpace(pData._shapeDirLocal)
        elseif pData._dirGlobal then
            dirVec = pData._dirLocalVec
        else
            dirVec = startCF.Rotation:VectorToWorldSpace(pData._dirLocalVec)
        end
        -- Cached for UpdateLightning's Speed-along-direction origin motion.
        pData._lastDirWorld = dirVec
        endPos = startPos + dirVec * pData._length
    end
    pData._lastStartPos = startPos
    pData._lastEndPos = endPos
    return startCF, startPos, endPos
end

return Endpoints
