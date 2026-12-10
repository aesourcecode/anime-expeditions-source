--[[
    Qwinkle's Part-Icles runtime, by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script in this module: free in your own experiences,
    no redistribution, resale or repackaging; monetized experiences credit Qwinkle's Part-Icles.
]]

--[[
    Lightning mixin  -  Emit, Animate and Update for part-based lightning. The visual is a Model of
    segment parts cloned from the RenderTemplate; BoltGen rolls the geometry at JitterRate, and each
    frame only steps transparency, colour and the tip's reveal. Buffers live on a per-model rig, so a
    pooled bolt allocates nothing. Endpoints: "Point" (to the Target, read live) or "Directional"
    (EmissionDirection and SpreadAngle for Length). Animate plays a copy; the source is never written.
]]

local GraphMod = require(script.Parent.Graph)
local ContainerFade = require(script.Parent.Container.Fade)
local RangeMod = require(script.Parent.Range)
local Pool = require(script.Parent.Pool)
local Constants = require(script.Parent.PartConstants)
local AxisLinksMod = require(script.Parent.AxisLinks)
local NestedEmit = require(script.Parent.NestedEmit)
local ParticlesMod = require(script.Parent.Particles)
local TurbulenceMod = require(script.Parent.Turbulence)
local EventsMod = require(script.Parent.Events)
local BoltGen = require(script.BoltGen)

local DirectionVectors = Constants.DirectionVectors

local RigMod = require(script.Rig)
local buildRig = RigMod.buildRig
local acquireBolt = RigMod.acquireBolt
local layoutFor = RigMod.layoutFor
local flushCFrames = RigMod.flushCFrames
local FAR_CFRAME = RigMod.FAR_CFRAME

-- Fresh rolls a frame under frame pressure; the rest wait a frame (pData._rollPending).
-- Calm scenes are untouched.
local ROLL_BUDGET = 8
local PRESSURE_ON = 1 / 40
local PRESSURE_OFF = 1 / 55
local _frameStamp = -1
local _rollsUsed = 0
local _budgetActive = false
local _calmFrames = 0

return function(Particle)
    -- Shared by the Emit and EmitAnimate dispatch.
    function Particle._isLightning(item)
        return item:IsA("BasePart") and item:GetAttribute("IsLightning") == true
    end

    local EndpointsMod = require(script.Endpoints)
    local ImpactDisk = require(script.ImpactDisk)
    local sampleShape = EndpointsMod.sampleShape
    local resolveEndpoints = EndpointsMod.resolveEndpoints

    -- Writes the planned Sizes (BoltGen.planSizes picks the parts that changed); every
    -- Size write goes through here or the plan's caches lie.
    local function writeSizes(rig, thick, force)
        local writes = BoltGen.planSizes(rig, thick, force)
        for k = 1, writes do
            local i = rig.sizeWriteIdx[k]
            local w = math.max(0.05, thick * rig.widthScale[i] * rig.taper[i])
            rig.parts[i].Size = Vector3.new(w, w, rig.segLen[i])
        end
    end

    -- One roll: endpoints, BoltGen, scroll overlay, sizes.
    local function applyRoll(pData, atEmit)
        local rig = pData._rig
        local startCF, startPos, endPos = resolveEndpoints(pData)
        pData._totalLen = BoltGen.roll(rig, pData, startPos, endPos, FAR_CFRAME)
        if pData._shapeMode ~= "Jitter" then
            BoltGen.applyScroll(rig, pData, pData._scrollPhase or 0)
            BoltGen.applyScrollForks(rig, pData, pData._scrollPhase or 0)
        end
        RigMod.applyTaper(rig, pData.Graphs.ThicknessProfile, pData.Seeds.ThicknessProfile, pData._totalLen)
        -- Slots coming back from parked take their cached look again (not at emit:
        -- writeVisuals covers it).
        local newlyLive = BoltGen.diffLive(rig)
        local gradient = pData.Graphs.Gradient
        if not atEmit and newlyLive > 0 then
            local trans = pData._curShownTrans
            local color = not gradient and pData._curColor or nil
            for k = 1, newlyLive do
                local idx = rig.newlyLiveIdx[k]
                local seg = rig.parts[idx]
                if trans then
                    seg.Transparency = trans
                end
                if color then
                    seg.Color = color
                end
                local decal = rig.decals[idx]
                if decal then
                    if trans then
                        decal.Transparency = trans
                    end
                    if color then
                        decal.Color3 = color
                    end
                end
            end
        end
        -- Spatial Gradient: each live part's colour at its arc position, now; with a
        -- still Color the visuals are written once, so rolled arcs would keep stale
        -- colours.
        if gradient and not pData.SkipColor then
            local invReveal = 1 / math.max(rig.maxReveal or 0, 1e-4)
            local tint = pData._curTint
            for i = 1, rig.partCount do
                if rig.prevLive[i] then
                    local arcFrac = math.clamp((rig.revealDist[i] + rig.segLen[i] * 0.5) * invReveal, 0, 1)
                    local g = GraphMod.QueryColorPointWithTime(arcFrac, gradient)
                    rig.gradColor[i] = g
                    if not atEmit then
                        local c = tint
                                and Color3.new(
                                    math.min(g.R * tint.R, 1),
                                    math.min(g.G * tint.G, 1),
                                    math.min(g.B * tint.B, 1)
                                )
                            or g
                        rig.parts[i].Color = c
                        local decal = rig.decals[i]
                        if decal then
                            decal.Color3 = c
                        end
                    end
                end
            end
        end
        writeSizes(rig, pData._curThick or 0.15, atEmit)
        pcall(function()
            pData.VisualPart.WorldPivot = CFrame.new(startPos) * startCF.Rotation
        end)
        flushCFrames(pData, atEmit)
        if pData._impactDisk then
            ImpactDisk.place(pData, startPos, endPos)
        end
    end

    -- Visuals at a step: graphs sampled, then written; parked slots skip (applyRoll
    -- restores them).
    local function writeVisuals(pData, t)
        local graphs, seeds = pData.Graphs, pData.Seeds
        local trans = graphs.Transparency and GraphMod.QueryPointsWithTime(t, graphs.Transparency, seeds.Transparency)
            or 0
        if pData.SkipTransparency then
            trans = pData._curTrans or trans
        end
        local bright = graphs.Brightness and GraphMod.QueryPointsWithTime(t, graphs.Brightness, seeds.Brightness) or 1
        local color
        if graphs.Color and not pData.SkipColor then
            local c = GraphMod.QueryColorPointWithTime(t, graphs.Color)
            color = Color3.new(math.min(c.R * bright, 1), math.min(c.G * bright, 1), math.min(c.B * bright, 1))
        end
        local thick = graphs.Thickness and GraphMod.QueryPointsWithTime(t, graphs.Thickness, seeds.Thickness)
        local rig = pData._rig
        local thickChanged = thick and thick ~= pData._curThick
        if thick then
            pData._curThick = thick
        end
        pData._curTrans = trans
        -- A Container's Transparency fades the bolt on top of its own.
        local shown = ContainerFade.number(trans, ContainerFade.of(pData._drive))
        pData._curShownTrans = shown
        pData._curBright = bright
        if color then
            pData._curColor = color
            -- For the Gradient's compose in applyRoll.
            pData._curTint = color
        end
        local gradient = graphs.Gradient
        for i = 1, rig.partCount do
            if rig.prevLive[i] then
                local seg = rig.parts[i]
                seg.Transparency = shown
                local decal = rig.decals[i]
                if decal then
                    decal.Transparency = shown
                end
                if color then
                    local c = color
                    if gradient then
                        local g = rig.gradColor[i]
                        if g then
                            c = Color3.new(
                                math.min(g.R * color.R, 1),
                                math.min(g.G * color.G, 1),
                                math.min(g.B * color.B, 1)
                            )
                        end
                    end
                    seg.Color = c
                    if decal then
                        decal.Color3 = c
                    end
                end
            end
        end
        if thickChanged then
            writeSizes(rig, thick, false)
        end
        if pData._impactDisk then
            ImpactDisk.write(pData, t)
        end
    end

    local PDataBuilder = require(script.PDataBuilder)
    local buildPData = PDataBuilder.build

    -- Seek mode's rays: OnHit's filter, the engine's folders left out, CanCollide
    -- respected.
    local function buildSeekParams(self, pData)
        if pData._endpointMode ~= "Seek" then
            return
        end
        local p = EventsMod.makeHitParams(pData)
        p.RespectCanCollide = true
        pcall(function()
            p:AddToFilter(self:GetFolder())
            p:AddToFilter(self:GetPoolFolder())
        end)
        pData._seekRayFn = function(origin, disp)
            return workspace:Raycast(origin, disp, p)
        end
    end

    -- OnHit at each strike point found (Seek mode); Events.reserveFrameFire limits
    -- retarget spam.
    local function fireSeekHit(self, pData)
        if not pData._seekNewHit then
            return
        end
        -- A glide holds the fire until the strike point arrives.
        if not EndpointsMod.glideArrived(pData) then
            return
        end
        pData._seekNewHit = nil
        if not (pData.Events and pData.Events.OnHit and pData._seekHit) then
            return
        end
        local hit = pData._seekHit
        local payload = EventsMod.makePayload(self, pData, "OnHit", nil)
        payload.HitInstance = hit.Instance
        payload.Other = hit.Instance
        payload.HitPosition = hit.Position
        payload.HitNormal = hit.Normal
        EventsMod.fire(self, pData, "OnHit", pData.EventChainCtx, payload)
    end

    -- One bolt.
    function Particle:EmitLightning(item, link, emitCtx)
        if not item or not item.Parent then
            return
        end
        local data = self:GetEmitData(item, emitCtx)
        if not data or not data.RenderTemplate then
            return
        end

        local lifeTime = RangeMod.RandomValueFromRange(data.Lifetime)
        if lifeTime <= 0 then
            lifeTime = 0.001
        end

        local model, rig = acquireBolt(data)
        local pData = buildPData(item, data, model, rig, lifeTime, emitCtx)
        -- Nested: the bolt's origin rides the emitted parent's live CFrame.
        pData._parentLink = link
        -- In a Matte: the segments are windows in its layer (Matte/init).
        self:_matteCarry(emitCtx, pData, rig.parts, "Spine", rig.mainSegs)

        -- An event's origin is the bolt's start for its whole life.
        if emitCtx then
            local originCF
            if emitCtx.EventOriginResolver then
                originCF = emitCtx.EventOriginResolver()
            end
            originCF = originCF or emitCtx.EventOriginCF
            if originCF then
                pData._startCFOverride = (emitCtx.UseFullOrigin and originCF)
                    or CFrame.new(originCF.Position) * item.CFrame.Rotation
            end
        end

        Particle._seedTsOverride(pData, item)
        if data.Pool ~= false then
            pData._sourceRT, pData._poolKind = data.RenderTemplate, "Lightning"
        end

        -- Frame 0: thickness, a roll (before parenting: plain CFrame writes), visuals.
        pData._curThick = data.Thickness and GraphMod.QueryPointsWithTime(0, data.Thickness, pData.Seeds.Thickness)
            or 0.15
        buildSeekParams(self, pData)
        -- An emit's roll never waits but counts against the budget.
        _rollsUsed += 1
        applyRoll(pData, true)
        writeVisuals(pData, 0)

        model.Parent = data.EmitParent or self:GetFolder()
        ImpactDisk.attach(self, pData, data)
        Pool.restoreTrails(model, "Lightning")
        ParticlesMod.EnableEmit(model, self:_makeAliveCheck())

        self:_registerEmit(pData, emitCtx)
        NestedEmit.walk(self, data.RenderTemplate, model, pData._nestedAlive, emitCtx)
        fireSeekHit(self, pData)
    end

    -- Animate: one lasting bolt per source, a copy.
    function Particle:EmitLightningAnimate(item, link, emitCtx)
        if not item or not item.Parent then
            return
        end
        if self.ActiveAnimates[item] then
            return
        end
        local data = self:GetEmitData(item, emitCtx)
        if not data or not data.RenderTemplate then
            return
        end

        local lifeTime = RangeMod.RandomValueFromRange(data.Lifetime)
        if lifeTime <= 0 then
            lifeTime = 0.001
        end

        local model, rig = buildRig(data)
        model:SetAttribute("_PartIcleEmit", true)
        local pData = buildPData(item, data, model, rig, lifeTime, emitCtx)
        pData._parentLink = link
        pData.IsAnimate = true
        pData.AnimateItem = item

        Particle._seedTsOverride(pData, item)
        pData._curThick = data.Thickness and GraphMod.QueryPointsWithTime(0, data.Thickness, pData.Seeds.Thickness)
            or 0.15
        buildSeekParams(self, pData)
        -- An emit's roll never waits but counts against the budget.
        _rollsUsed += 1
        applyRoll(pData, true)
        writeVisuals(pData, 0)

        model.Parent = data.EmitParent or self:GetFolder()
        ImpactDisk.attach(self, pData, data)
        ParticlesMod.EnableEmit(model, self:_makeAliveCheck())

        self.ActiveAnimates[item] = pData
        self:_registerEmit(pData, emitCtx)
        NestedEmit.walk(self, data.RenderTemplate, model, pData._nestedAlive, emitCtx)
        fireSeekHit(self, pData)
    end

    -- Per frame; an idle frame is a few compares and allocates nothing.
    function Particle:UpdateLightning(pData, dt, currentTime)
        -- The signed timescale header, as in UpdateHighlight.
        local real_i = math.min(math.max((currentTime - pData.StartTime) / pData.LifeTime, 0), 1)
        local ts
        if pData._tsOverride ~= nil and currentTime < (pData._tsOverrideUntil or 0) then
            ts = pData._tsOverride
        else
            ts = pData.Graphs.Timescale
                    and GraphMod.QueryPointsWithTime(real_i, pData.Graphs.Timescale, pData.Seeds.Timescale)
                or 1
        end
        local dtTs = dt * ts
        local lifeTime = pData.LifeTime
        local prevEff = pData._effectiveElapsed or 0
        local newEff = prevEff + (pData._timeFrozen and 0 or dtTs)
        if newEff < 0 then
            newEff = 0
        end
        if newEff > lifeTime then
            newEff = lifeTime
        end
        pData._effectiveElapsed = newEff

        local model = pData.VisualPart
        if not model or not model.Parent then
            return true
        end
        if pData.TotalKeyFrames <= 0 then
            return true
        end
        local isDying = real_i >= 1 and (newEff >= lifeTime or newEff <= 0)

        local rig = pData._rig

        -- The first bolt of a frame resets the budget and judges the pressure (two calm
        -- frames to relax).
        if currentTime ~= _frameStamp then
            _frameStamp = currentTime
            _rollsUsed = 0
            if dt > PRESSURE_ON then
                _budgetActive = true
                _calmFrames = 0
            elseif _budgetActive then
                if dt < PRESSURE_OFF then
                    _calmFrames += 1
                    if _calmFrames >= 2 then
                        _budgetActive = false
                    end
                else
                    _calmFrames = 0
                end
            end
        end

        -- No geometry on the death frame; the last keyframe still writes, for a lingering
        -- bolt.
        if not isDying then
            -- Origin motion: Speed (drag-damped), Acceleration and PosOffset, picked up
            -- at the next roll. By the clamped effective time, so it stops when the clock
            -- pins.
            local mdt = newEff - prevEff
            if pData._hasMotion and mdt ~= 0 then
                local li = math.min(math.max(newEff / lifeTime, 0), 1)
                local sp = pData.Graphs.Speed
                        and GraphMod.QueryPointsWithTime(li, pData.Graphs.Speed, pData.Seeds.Speed)
                    or 0
                if pData._drag ~= 0 then
                    sp = sp * math.exp(-pData._drag * newEff)
                end
                pData._motionAccelVel = pData._motionAccelVel + pData._accel * mdt
                pData._motionOffset = pData._motionOffset
                    + (pData._lastDirWorld or Vector3.zero) * (sp * mdt)
                    + pData._motionAccelVel * mdt
            end
            if pData._hasDisp then
                local li = math.min(math.max(newEff / lifeTime, 0), 1)
                local ox = pData.Graphs.PosOffsetX
                        and GraphMod.QueryPointsWithTime(li, pData.Graphs.PosOffsetX, pData.Seeds.PosOffsetX)
                    or 0
                local oy = pData.Graphs.PosOffsetY
                        and GraphMod.QueryPointsWithTime(li, pData.Graphs.PosOffsetY, pData.Seeds.PosOffsetY)
                    or 0
                local oz = pData.Graphs.PosOffsetZ
                        and GraphMod.QueryPointsWithTime(li, pData.Graphs.PosOffsetZ, pData.Seeds.PosOffsetZ)
                    or 0
                pData._dispRaw = Vector3.new(ox, oy, oz)
            end
            if pData._hasTurb then
                local li = math.min(math.max(newEff / lifeTime, 0), 1)
                pData._turbRaw = TurbulenceMod.sampleRaw(
                    pData.Graphs.Turbulence,
                    pData.Seeds.Turbulence,
                    pData._turbSeed,
                    pData._turbFreq,
                    lifeTime,
                    li
                )
            end
            -- A roll the budget held last frame goes now, past the cap; dropped on a
            -- death frame.
            if pData._rollPending and pData._rollPendingStamp ~= currentTime then
                pData._rollPending = nil
                pData._rollPendingStamp = nil
                pData._jitterAccum = 0
                _rollsUsed += 1
                applyRoll(pData, false)
                fireSeekHit(self, pData)
            end

            -- Seek glide: the strike point moves at RetargetSpeed; a bolt with no jitter
            -- rolls here to show it.
            if EndpointsMod.glideStep(pData, math.abs(mdt)) and pData._jitterInterval == math.huge then
                if _budgetActive and _rollsUsed >= ROLL_BUDGET then
                    pData._rollPending = true
                    pData._rollPendingStamp = currentTime
                else
                    _rollsUsed += 1
                    applyRoll(pData, false)
                    fireSeekHit(self, pData)
                end
            end

            -- Jitter rolls at JitterRate (reversed time too); a hitch rolls once, never a
            -- burst.
            pData._jitterAccum += math.abs(dtTs)
            if pData._jitterAccum >= pData._jitterInterval and not pData._rollPending then
                if _budgetActive and _rollsUsed >= ROLL_BUDGET then
                    pData._rollPending = true
                    pData._rollPendingStamp = currentTime
                else
                    pData._jitterAccum = 0
                    _rollsUsed += 1
                    applyRoll(pData, false)
                    fireSeekHit(self, pData)
                end
            end

            -- Tip reveal (GrowthSpeed), by effective time so it reverses.
            if pData._lSpeed ~= 0 then
                local tip = math.abs(pData._lSpeed) * newEff
                if tip ~= pData._tipDist then
                    pData._tipDist = tip
                    if pData._growReversed then
                        if pData._shapeMode == "Jitter" then
                            flushCFrames(pData, false)
                        end
                    elseif pData._shapeMode == "Jitter" then
                        local order, rd, wcf, rcf = rig.revealOrder, rig.revealDist, rig.writeCFs, rig.rollCFs
                        local ptr = pData._revealPtr
                        local dirty = false
                        while ptr < rig.partCount and rd[order[ptr + 1]] <= tip do
                            ptr += 1
                            local idx = order[ptr]
                            wcf[idx] = rcf[idx]
                            dirty = true
                        end
                        while ptr > 0 and rd[order[ptr]] > tip do
                            local idx = order[ptr]
                            wcf[idx] = FAR_CFRAME
                            dirty = true
                            ptr -= 1
                        end
                        pData._revealPtr = ptr
                        if dirty then
                            workspace:BulkMoveTo(rig.parts, rig.writeCFs, Enum.BulkMoveMode.FireCFrameChanged)
                        end
                    end
                end
            end

            -- Scroll modes: the Perlin wave's phase advances and the main segments are
            -- written.
            if pData._shapeMode ~= "Jitter" then
                pData._scrollPhase += pData._scrollSpeed * (pData._timeFrozen and 0 or dtTs)
                BoltGen.applyScroll(rig, pData, pData._scrollPhase)
                BoltGen.applyScrollForks(rig, pData, pData._scrollPhase)
                -- Scroll never changes which slots live.
                writeSizes(rig, pData._curThick or 0.15, false)
                flushCFrames(pData, false)
            end
        end

        local targetStep = math.floor(math.min(math.max(newEff / lifeTime, 0), 1) * pData.TotalKeyFrames)
        if targetStep ~= pData.CurrentStep then
            pData.CurrentStep = targetStep
            writeVisuals(pData, targetStep / pData.TotalKeyFrames)
        end

        return isDying
    end

    -- An AnimateLoop cycle: settings read again, spread and length rolled, growth and
    -- jitter reset; the rig rebuilt when the part count changed.
    function Particle:_refreshLightningAnimate(pData, freshData)
        -- A bolt never follows by LinkTrack: its origin rides _userLink through
        -- Endpoints.
        pData.Link = nil
        pData._userLink = freshData.Link
        pData._originPivotRot = nil
        pData._originLinkCF = nil
        pData._endpointMode = freshData.TargetMode == "Seek" and "Seek"
            or (
                (freshData.TargetMode == "Point" and freshData.Target and freshData.Target.Parent) and "Point"
                or "Directional"
            )
        pData._target = freshData.Target
        -- Seek: the radius rolled again and the strike found again each cycle.
        pData._seekRadius = math.max(RangeMod.RandomValueFromRange(freshData.SeekRadius), 1)
        pData._seekRetarget = freshData.SeekRetarget == true
        pData._seekBias = math.clamp(freshData.SeekBias or 0, 0, 1)
        pData._retargetSpeed = math.max(freshData.RetargetSpeed or 0, 0)
        pData._seekHit = nil
        pData._seekFallbackDir = nil
        pData._seekNewHit = nil
        pData._seekCurrentPos = nil
        pData._seekGoalPos = nil
        buildSeekParams(self, pData)
        pData._length = math.max(0.1, RangeMod.RandomValueFromRange(freshData.Length))
        pData._amplitude = RangeMod.RandomValueFromRange(freshData.Amplitude)
        pData._decay = RangeMod.RandomValueFromRange(freshData.AmplitudeDecay)
        pData._forkChance = RangeMod.RandomValueFromRange(freshData.ForkChance)
        pData._forkDepth = math.floor(RangeMod.RandomValueFromRange(freshData.ForkDepth) + 0.5)
        pData._forkLenScale = RangeMod.RandomValueFromRange(freshData.ForkLengthScale)
        pData._sag = RangeMod.RandomValueFromRange(freshData.Sag)
        pData._sagShape = RangeMod.RandomValueFromRange(freshData.SagShape)
        pData._shapeMode = freshData.ShapeMode or "Jitter"
        pData._scrollSpeed = RangeMod.RandomValueFromRange(freshData.ScrollSpeed)
        pData._waves = math.max(0.25, RangeMod.RandomValueFromRange(freshData.Waves))
        pData._scrollPhase = 0
        pData._noiseSeedA = math.random() * 1000
        pData._noiseSeedB = 500 + math.random() * 1000
        local jitterHz = RangeMod.RandomValueFromRange(freshData.JitterRate)
        pData._jitterInterval = jitterHz > 0 and 1 / jitterHz or math.huge
        pData._jitterAccum = 0
        local growthSpeed = RangeMod.RandomValueFromRange(freshData.GrowthSpeed)
        pData._lSpeed = growthSpeed
        pData._growReversed = growthSpeed < 0
        pData._tipDist = 0
        pData._revealPtr = 0
        local dirInfo = DirectionVectors[freshData.EmissionDirection] or DirectionVectors[Enum.NormalId.Top]
        local localAxis = CFrame.new()[dirInfo.vector] * dirInfo.multiplier
        local spread = freshData.SpreadAngle or Vector2.new(0, 0)
        local rotS =
            AxisLinksMod.sampleRangeAxes(freshData, freshData.AxisLinks, { "RotX", "RotY", "RotZ" }, RangeMod, nil)
        local rotXYZ =
            Constants.composeRotation(freshData.RotOrder or "Global", rotS.RotX or 0, rotS.RotY or 0, rotS.RotZ or 0)
        local cf = CFrame.lookAt(Vector3.zero, localAxis)
        if freshData.DirMode == "Local" then
            cf = cf * rotXYZ
        end
        if spread.X > 0 or spread.Y > 0 then
            cf = cf
                * CFrame.Angles(
                    math.rad((math.random() * 2 - 1) * spread.X),
                    math.rad((math.random() * 2 - 1) * spread.Y),
                    0
                )
        end
        pData._dirLocalVec = cf.LookVector
        pData._dirGlobal = freshData.DirMode == "Global"
        pData._originRot = rotXYZ
        local posS =
            AxisLinksMod.sampleRangeAxes(freshData, freshData.AxisLinks, { "PosX", "PosY", "PosZ" }, RangeMod, nil)
        local px, py, pz = posS.PosX or 0, posS.PosY or 0, posS.PosZ or 0
        if px ~= 0 or py ~= 0 or pz ~= 0 then
            pData._originOffset = Vector3.new(px, py, pz)
            pData._originOffsetGlobal = freshData.PosMode == "Global"
        else
            pData._originOffset = nil
        end
        -- Origin motion starts over each cycle.
        pData._accel = freshData.Acceleration or Vector3.zero
        pData._drag = freshData.Drag or 0
        pData._dispMode = freshData.DisplacementMode or "Global"
        pData._motionOffset = Vector3.zero
        pData._motionAccelVel = Vector3.zero
        pData._dispRaw = nil
        pData._hasMotion = PDataBuilder.liveGraph(freshData.Speed) ~= nil or pData._accel.Magnitude > 0
        pData._hasDisp = PDataBuilder.liveGraph(freshData.PosOffsetX) ~= nil
            or PDataBuilder.liveGraph(freshData.PosOffsetY) ~= nil
            or PDataBuilder.liveGraph(freshData.PosOffsetZ) ~= nil
        -- Gradient, Taper and Turbulence read again; a new noise seed per cycle.
        pData.Graphs.Gradient = PDataBuilder.liveColor(freshData.Gradient)
        pData.Graphs.ThicknessProfile = PDataBuilder.liveProfile(freshData.ThicknessProfile)
        pData.Seeds.ThicknessProfile = GraphMod.GenerateSeed(pData.Graphs.ThicknessProfile)
        pData.Graphs.Turbulence = TurbulenceMod.isLive(freshData.Turbulence)
        pData._hasTurb = pData.Graphs.Turbulence ~= nil
        pData._turbFreq = freshData.TurbulenceFrequency or 1
        pData._turbSeed = math.random() * 997 + 0.5
        pData._turbRaw = nil
        sampleShape(pData, freshData, pData.AnimateItem)

        local expected = layoutFor(freshData)
        if expected ~= pData._rig.partCount and freshData.RenderTemplate then
            local oldModel = pData.VisualPart
            local parent = oldModel and oldModel.Parent
            local model, rig = buildRig(freshData)
            model:SetAttribute("_PartIcleEmit", true)
            pData.VisualPart = model
            pData._rig = rig
            model.Parent = parent or self:GetFolder()
            if oldModel then
                pcall(function()
                    oldModel:Destroy()
                end)
            end
        end
        -- After any rig rebuild, so the clamp sees the current segments.
        pData._segCount =
            math.clamp(math.floor(RangeMod.RandomValueFromRange(freshData.SegmentCount) + 0.5), 2, pData._rig.mainSegs)

        pData._curThick = freshData.Thickness
                and GraphMod.QueryPointsWithTime(0, freshData.Thickness, pData.Seeds.Thickness)
            or pData._curThick
        ImpactDisk.refresh(self, pData, freshData)
        -- A held roll from the old cycle is dropped.
        pData._rollPending = nil
        pData._rollPendingStamp = nil
        _rollsUsed += 1
        applyRoll(pData, false)
        writeVisuals(pData, 0)
        fireSeekHit(self, pData)
    end
end
