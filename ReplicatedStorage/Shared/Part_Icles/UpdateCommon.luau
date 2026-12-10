--[[
    UpdateCommon  -  per-frame displacement helpers shared by the Part, Attachment and Model update
    mixins (Update.luau, UpdateAttachment.luau, UpdateModel.luau).
]]

local GraphMod = require(script.Parent.Graph)
local Constants = require(script.Parent.PartConstants)
local Turbulence = require(script.Parent.Turbulence)

local TURNING = Constants.TURNING_DISPLACEMENT

-- The three PosOffset graphs at normalized life steppedI, in no frame yet.
local function _rawOffset(pData, steppedI)
    local oX = pData._staticPosOffsetX
        or (pData.Graphs.PosOffsetX and GraphMod.QueryPointsWithTime(
            steppedI,
            pData.Graphs.PosOffsetX,
            pData.Seeds.PosOffsetX
        ))
        or 0
    local oY = pData._staticPosOffsetY
        or (pData.Graphs.PosOffsetY and GraphMod.QueryPointsWithTime(
            steppedI,
            pData.Graphs.PosOffsetY,
            pData.Seeds.PosOffsetY
        ))
        or 0
    local oZ = pData._staticPosOffsetZ
        or (pData.Graphs.PosOffsetZ and GraphMod.QueryPointsWithTime(
            steppedI,
            pData.Graphs.PosOffsetZ,
            pData.Seeds.PosOffsetZ
        ))
        or 0
    return oX, oY, oZ
end

-- PosOffsetX/Y/Z over-life graph → per-frame delta added to displacement.
-- Difference-based: sample absolute offset at t_norm in the DisplacementMode frame,
-- subtract _prevWorldOff. LocalCF accumulator integrates correctly. Three frames mirror
-- DirMode (Speed direction): Global = world axes (no rotation applied) Local =
-- SpawnRotation (post-RotXYZ particle frame; per-particle RotXYZ rotates the path → fans
-- / scatter / convergence patterns) RigidLocal = SpawnEmitterRotation (emitter frame at
-- spawn, pre-RotXYZ; path follows emitter orientation but not particle tumble) A fourth,
-- Rotating, follows the particle as it turns: _turnedFrameDelta below. Returns (delta,
-- isLinkLocal). isLinkLocal is true when the offset is already in link-local space (Local
-- or RigidLocal under a useVOS link) and so must NOT be VOS'd again — see
-- _composeLocalDelta. A Global offset is the world's and is VOS'd.
local function _posOffsetFrameDelta(pData, steppedI, useVOS)
    if not (pData.HasPosOffsetGraphs or pData.HasTurbulence) then
        return Vector3.zero, false
    end
    local delta = Vector3.zero
    if pData.HasPosOffsetGraphs then
        local oX, oY, oZ = _rawOffset(pData, steppedI)
        local worldOff = Constants.resolveDisplacement(
            Vector3.new(oX, oY, oZ),
            pData.DisplacementMode or "Global",
            pData.SpawnRotation,
            pData.SpawnEmitterRotation,
            pData._displacementMirrorX,
            pData._displacementMirrorY,
            pData._displacementMirrorZ
        )
        delta = worldOff - pData._prevWorldOff
        pData._prevWorldOff = worldOff
    end
    -- Turbulence keeps its own telescoping accumulator (_prevTurbOff): OnHit Bounce
    -- mirrors re-baseline only _prevWorldOff, and noise never mirrors.
    if pData.HasTurbulence then
        delta = delta + Turbulence.frameDelta(pData, steppedI)
    end
    -- SpawnRotation and SpawnEmitterRotation are both captured link-local under a link
    -- (the emits take them from the link-local spawn frame), so a Local or RigidLocal
    -- delta is link-local already. Flag it so the apply site skips a second VOS, which
    -- would take the link's rotation out twice and precess the path around a spinning
    -- Weld.
    local isLinkLocal = useVOS and (pData.DisplacementMode or "Global") ~= "Global"
    return delta, isLinkLocal
end

-- True when a play's PosOffset graphs follow its rotation (DisplacementMode "Rotating").
-- The update mixins then step it keyframe by keyframe, as they do a VelocityVectored
-- play.
local function _turnsDisplacement(pData)
    return pData.HasPosOffsetGraphs == true and pData.DisplacementMode == TURNING
end

-- The rotation graphs at the start of a play's life.
local function _startAngles(pData, rotDamp)
    local rotX = (
        pData._staticRotSpeedX or GraphMod.QueryPointsWithTime(0, pData.Graphs.RotSpeedX, pData.Seeds.RotSpeedX)
    ) * rotDamp
    local rotY = (
        pData._staticRotSpeedY or GraphMod.QueryPointsWithTime(0, pData.Graphs.RotSpeedY, pData.Seeds.RotSpeedY)
    ) * rotDamp
    local rotZ = (
        pData._staticRotSpeedZ or GraphMod.QueryPointsWithTime(0, pData.Graphs.RotSpeedZ, pData.Seeds.RotSpeedZ)
    ) * rotDamp
    return rotX, rotY, rotZ
end

-- One step of a "Rotating" displacement: the graphs' change since the last step, laid
-- along the particle's own axes mid-step (Constants.midRotation). With no rotation it is
-- "Local". The turn is counted per keyframe (pData._turnX/Y/Z), not per frame as AccRot
-- is, so the path depends on the keyframe alone. rotSpeedX/Y/Z: the step's graphs, scaled
-- by rotDamp. Must step as PreSimulate does. EngineReplay clears _prevRawOff and
-- _turnX/Y/Z each cycle. Returns (delta, isLinkLocal): SpawnRotation is link-local under
-- a useVOS link.
local function _turnedFrameDelta(pData, steppedI, useVOS, stepDir, rotDamp, rotSpeedX, rotSpeedY, rotSpeedZ)
    local lastX, lastY, lastZ = pData._turnX, pData._turnY, pData._turnZ
    local turnX, turnY, turnZ = rotSpeedX, rotSpeedY, rotSpeedZ
    if pData.RotMode == "Speed" then
        local stepSeconds = pData.LifeTime / pData.TotalKeyFrames * stepDir
        lastX = lastX or 0
        lastY = lastY or 0
        lastZ = lastZ or 0
        turnX = lastX + rotSpeedX * stepSeconds
        turnY = lastY + rotSpeedY * stepSeconds
        turnZ = lastZ + rotSpeedZ * stepSeconds
    elseif not lastX then
        lastX, lastY, lastZ = _startAngles(pData, rotDamp)
    end
    pData._turnX, pData._turnY, pData._turnZ = turnX, turnY, turnZ
    local spinX = pData._spinAccumX or 0
    local spinY = pData._spinAccumY or 0
    local spinZ = pData._spinAccumZ or 0
    local turn = Constants.midRotation(
        pData.RotOrder or "Global",
        lastX + spinX,
        lastY + spinY,
        lastZ + spinZ,
        turnX + spinX,
        turnY + spinY,
        turnZ + spinZ
    )

    local oX, oY, oZ = _rawOffset(pData, steppedI)
    local raw = Vector3.new(oX, oY, oZ)
    local last = pData._prevRawOff
    if not last then
        -- The emit laid the offset of t = 0 already, in the spawn frame.
        last = Vector3.new(_rawOffset(pData, 0))
    end
    pData._prevRawOff = raw
    local delta = (pData.SpawnRotation * turn):VectorToWorldSpace(raw - last)
    -- OnHit Bounce mirrors the path that is still to come about the surfaces it struck.
    local mirrorX = pData._displacementMirrorX
    if mirrorX then
        delta = mirrorX * delta.X + pData._displacementMirrorY * delta.Y + pData._displacementMirrorZ * delta.Z
    end
    if pData.HasTurbulence then
        delta = delta + Turbulence.frameDelta(pData, steppedI)
    end
    return delta, useVOS
end

-- Stack a frame's displacement into a link-local LocalCF accumulator. The world-built
-- velocity is VOS'd into link-local when welded; a link-local PosOffset is added as-is.
-- motionFactor scales the whole spatial delta (Speed + Accel + PosOffset) by the parent
-- Model's scale for nested particles (1 otherwise) — applied to the sum so it stays
-- coherent.
local function _composeLocalDelta(parentCF, useVOS, velWorld, posDelta, posIsLinkLocal, motionFactor)
    if not useVOS then
        return (velWorld + posDelta) * motionFactor
    end
    local velLocal = parentCF:VectorToObjectSpace(velWorld)
    local posLocal = posIsLinkLocal and posDelta or parentCF:VectorToObjectSpace(posDelta)
    return (velLocal + posLocal) * motionFactor
end

local UpdateCommon = {}
UpdateCommon._posOffsetFrameDelta = _posOffsetFrameDelta
UpdateCommon._composeLocalDelta = _composeLocalDelta
UpdateCommon._turnsDisplacement = _turnsDisplacement
UpdateCommon._turnedFrameDelta = _turnedFrameDelta

return UpdateCommon
