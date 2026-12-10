--[[
    Qwinkle's Part-Icles runtime, by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script in this module: free in your own experiences,
    no redistribution, resale or repackaging; monetized experiences credit Qwinkle's Part-Icles.
]]

--[[
    EngineReplay mixin  -  one more AnimateLoop cycle: properties read again so edits show, motion,
    collision and graph state reset, nested emits fired again, the clock restarted. Engine's death
    branch calls it; the pData stays in ActiveEmits.
]]

local GraphMod = require(script.Parent.Graph)
local RangeMod = require(script.Parent.Range)
local Constants = require(script.Parent.PartConstants)
local LinkCF = require(script.Parent.LinkCF)
local Pool = require(script.Parent.Pool)
local StaticPass = require(script.Parent.StaticPass)
local AxisLinksMod = require(script.Parent.AxisLinks)
local NestedEmitMod = require(script.Parent.NestedEmit)
local Turbulence = require(script.Parent.Turbulence)
local DecalLayersMod = require(script.Parent.DecalLayers)
local MeshFramesMod = require(script.Parent.MeshFrames)
local AtRest = require(script.Parent.AtRest)

return function(Particle)
    -- Resets every per-cycle field and replays a cycle. Must match the per-type Emit
    -- setup.
    function Particle:_replayAnimateCycle(pData, currentTime)
        pData.StartTime = currentTime
        pData.CurrentStep = 0
        if pData.AccumulatedDT then
            pData.AccumulatedDT = 0
        end
        if pData.InitialLocalCF then
            pData.LocalCF = pData.InitialLocalCF
        end
        if pData.AccRotX then
            pData.AccRotX = 0
            pData.AccRotY = 0
            pData.AccRotZ = 0
        end
        -- Target acceleration starts fresh.
        if pData.TargetVel then
            pData.TargetVel = Vector3.zero
        end
        -- OnHit's collision state from a clean slate, BaseDirection from the emit's
        -- snapshot.
        pData._collisionStopped = false
        pData._spinRate = Vector3.zero
        pData._spinAccumX = 0
        pData._spinAccumY = 0
        pData._spinAccumZ = 0
        pData.SpeedMultiplier = 1
        if pData._accelVel then
            pData._accelVel = Vector3.zero
        end
        -- A Rotating displacement starts again (UpdateCommon._turnedFrameDelta).
        pData._prevRawOff = nil
        pData._turnX, pData._turnY, pData._turnZ = nil, nil, nil
        if pData._prevWorldOff then
            pData._prevWorldOff = Vector3.zero
            -- Bounce mirrors off.
            pData._displacementMirrorX = nil
            pData._displacementMirrorY = nil
            pData._displacementMirrorZ = nil
            -- PosOffset(0), so the start matches the spawn pose.
            if pData.HasPosOffsetGraphs and pData.Graphs and pData.SpawnRotation then
                local oX = pData.Graphs.PosOffsetX
                        and GraphMod.QueryPointsWithTime(0, pData.Graphs.PosOffsetX, pData.Seeds.PosOffsetX)
                    or 0
                local oY = pData.Graphs.PosOffsetY
                        and GraphMod.QueryPointsWithTime(0, pData.Graphs.PosOffsetY, pData.Seeds.PosOffsetY)
                    or 0
                local oZ = pData.Graphs.PosOffsetZ
                        and GraphMod.QueryPointsWithTime(0, pData.Graphs.PosOffsetZ, pData.Seeds.PosOffsetZ)
                    or 0
                if oX ~= 0 or oY ~= 0 or oZ ~= 0 then
                    local worldOff = Constants.resolveDisplacement(
                        Vector3.new(oX, oY, oZ),
                        pData.DisplacementMode or "Global",
                        pData.SpawnRotation,
                        pData.SpawnEmitterRotation
                    )
                    pData._prevWorldOff = worldOff
                    pData.LocalCF = pData.LocalCF + worldOff
                    if pData.VisualPart and pData.VisualPart.Parent then
                        if pData.Type == "Model" then
                            pcall(function()
                                pData.VisualPart:PivotTo(pData.VisualPart:GetPivot() + worldOff)
                            end)
                        else
                            pData.VisualPart.CFrame = pData.VisualPart.CFrame + worldOff
                        end
                    end
                end
            end
        end
        -- Without fresh data; with it, Turbulence.buildInto rolls again below.
        Turbulence.reprime(pData)
        if pData._initialBaseDirection then
            pData.BaseDirection = pData._initialBaseDirection
        end
        pData._lastOrientPos = nil
        -- Link and overlay bases back to the start pose, so the first frames do not
        -- compose on the last cycle's end.
        pData._localWorldCF, pData._postUpdateCF = pData.InitialLocalCF, pData.InitialLocalCF
        -- GraphBlender's search caches restart at index 1, or it extrapolates backwards.
        pData._lastTransIdx = nil
        pData._lastColorIdx = nil
        -- Without fresh data; with it, set again below once Timescale and LifeTime are
        -- read.
        pData._effectiveElapsed = GraphMod.InitialEffectiveElapsed(
            pData.Graphs and pData.Graphs.Timescale,
            pData.Seeds and pData.Seeds.Timescale,
            pData.LifeTime
        )
        pData._hitHistory = nil
        if pData.Type == "ImageLabel" then
            pData.PosX = 0
            pData.PosY = 0
            pData.EnvVelX = 0
            pData.EnvVelY = 0
            pData.AccRot = 0
        end
        local freshData =
            self:GetEmitData(pData.AnimateItem, pData._playOverrides and { Overrides = pData._playOverrides } or nil)
        if freshData then
            pData.Events = freshData.Events
            pData._killedManually = false
            pData._fireOnDeathOverride = false
            pData._hitFired = false
            pData.LifeTime = RangeMod.RandomValueFromRange(freshData.Lifetime)
            if pData.LifeTime <= 0 then
                pData.LifeTime = 0.001
            end
            pData.TotalKeyFrames = math.max(1, freshData.TotalKeyFrames)
            if freshData.ParticleData then
                pData.Acceleration = freshData.ParticleData.Acceleration
                pData.Drag = freshData.ParticleData.Drag
                pData.HasDrag = freshData.ParticleData.Drag ~= 0
                pData.HasAccel = freshData.ParticleData.Acceleration.Magnitude > 0
            end
            -- Live edits to AccelerationTowardsInstance, AccelTarget and InvertMotion
            -- take effect. Only VelocityVectored needs full iteration.
            pData.InvertMotion = freshData.InvertMotion or false
            pData.AccelTarget = freshData.AccelTarget
            pData.HasTargetAccel = freshData.AccelerationTowardsInstance == true
                and freshData.AccelTarget ~= nil
                and freshData.AccelStrength ~= nil
                and not pData.InvertMotion
            pData.TargetVel = Vector3.zero
            if freshData.VelocityVectored ~= nil then
                pData.VelocityVectored = freshData.VelocityVectored
            end
            pData.NeedsFullIteration = pData.VelocityVectored or false
            if freshData.RotMode then
                pData.RotMode = freshData.RotMode
                pData.NeedsRotAccum = (freshData.RotMode == "Speed") and not (pData.VelocityVectored or false)
            end
            -- Link and LinkMode read again, so a LinkSource change shows next cycle;
            -- nested plays keep theirs.
            if not pData._nestedDriven then
                pData.Link = pData._playLink or freshData.Link
                pData._frozenLinkCF = nil
            end
            pData.LinkMode = freshData.LinkMode
            pData.LinkAxes = freshData.LinkAxes
            pData._linkMaskRefCF = nil
            if pData.Link then
                pData._linkGen = Pool.linkGen(pData.Link)
            end
            LinkCF.captureEmitFrame(pData)
            -- RigidLocal: the link's pose now.
            if pData.Link and pData.Link.Parent then
                pData._rigidLocalParentCF = LinkCF.rigidWorldSnapshot(
                    pData.LinkMode,
                    pData.Link,
                    pData._linkLocal,
                    pData.LinkAxes,
                    pData._linkMaskRefCF
                ) or pData._rigidLocalParentCF
            end
            -- Per-type refreshes for the rest.
            if pData.Type == "ImageLabel" then
                self:_refreshImageLabelAnimateNonSpatial(pData, freshData)
            elseif pData.Type == "Lightning" then
                -- Also clears pData.Link.
                self:_refreshLightningAnimate(pData, freshData)
            elseif pData.Type == "CameraShake" then
                -- No VisualPart.
                self:_refreshCameraShakeAnimate(pData, freshData)
            elseif pData.Type == "Rocks" then
                self:_refreshRocksAnimate(pData, freshData)
            elseif pData.Type == "Rope" then
                -- Keeps its points unless the chain changed.
                self:_refreshRopeAnimate(pData, freshData)
            elseif pData.Type == "Distortion" then
                -- No VisualPart; Noise and Wave run on, Ripple restarts.
                self:_refreshDistortionAnimate(pData, freshData)
            else
                self:_refreshAnimateNonSpatial(pData, freshData)
            end
            -- Graphs StaticPass removed come back, so the refresh sees them; StaticPass
            -- runs again below.
            StaticPass.restoreFromFreshData(pData, freshData)
            AxisLinksMod.refreshLoopGraphsAndSeeds(pData, freshData, GraphMod)
            -- Turbulence read again; a new seed each cycle, except with InvertMotion,
            -- whose pre-simulation used it.
            if pData.Type == "Part" or pData.Type == "Attachment" or pData.Type == "Model" then
                Turbulence.buildInto(pData, freshData)
            end
            -- Static graphs found again (one turned dynamic is sampled again).
            StaticPass.apply(pData)
            if pData.Type == "ImageLabel" and pData._staticSizeScaleX and pData._staticSizeScaleY then
                pData._staticSizeScaleX = nil
                pData._staticSizeScaleY = nil
            end
            -- After the fresh Timescale and LifeTime.
            pData._effectiveElapsed = GraphMod.InitialEffectiveElapsed(
                pData.Graphs and pData.Graphs.Timescale,
                pData.Seeds and pData.Seeds.Timescale,
                pData.LifeTime
            )
            -- Distortion's phase reads the value above.
            if pData.Type == "Distortion" then
                self:_reseedDistortionPhase(pData)
            end
            -- ImageLabel InvertMotion: each cycle starts from the inverted end pose, as
            -- at emit.
            if pData.Type == "ImageLabel" then
                -- Under its own attribute name (GetData reads it directly).
                pData.InvertMotion = freshData.ImgInvertMotion or false
                if pData.InvertMotion then
                    local endX, endY, endVelX, endVelY = self:_computeImageLabelEndState(
                        freshData,
                        pData.DirX or 0,
                        pData.DirY or 0,
                        pData.LifeTime,
                        pData.Seeds
                    )
                    pData.PosX, pData.PosY = endX, endY
                    pData.EnvVelX, pData.EnvVelY = endVelX, endVelY
                    pData._effectiveElapsed = pData.LifeTime
                    pData._invertDtSign = -1
                else
                    pData._invertDtSign = nil
                end
            end
            -- With InvertMotion the cache is rebuilt (the step count may differ);
            -- without, dropped.
            if pData.InvertMotion and pData.AnimateItem and pData.AnimateItem.Parent then
                local restartCF
                local isAttachment = pData.Type == "Attachment"
                if pData.Type == "Model" then
                    local ok, cf = pcall(function()
                        return pData.AnimateItem:GetPivot()
                    end)
                    if ok then
                        restartCF = cf
                    end
                elseif isAttachment then
                    -- Parent-local, as EmitAnimate's.
                    restartCF = pData.AnimateItem.CFrame
                elseif pData.AnimateItem:IsA("BasePart") then
                    restartCF = pData.AnimateItem.CFrame
                end
                if restartCF then
                    local ok2, sim, effTKF = pcall(function()
                        if isAttachment then
                            return self:PreSimulateAttachmentForward(
                                freshData,
                                pData.Seeds,
                                restartCF,
                                pData.BaseDirection,
                                pData.SpreadRotation,
                                pData.LifeTime,
                                nil,
                                pData.SpawnEmitterRotation
                            )
                        else
                            return self:PreSimulateForward(
                                freshData,
                                pData.Seeds,
                                restartCF,
                                pData.BaseDirection,
                                pData.SpreadRotation,
                                pData.Link,
                                pData.LifeTime,
                                nil,
                                pData.SpawnEmitterRotation,
                                pData._linkLocal
                            )
                        end
                    end)
                    if ok2 then
                        pData.SimLocalCFrames = sim
                        if effTKF then
                            pData.TotalKeyFrames = effTKF
                        end
                    end
                end
            elseif not pData.InvertMotion then
                pData.SimLocalCFrames = nil
            end
            -- Beam: animated props and blender states rebuilt, base widths and curves
            -- read from the source now.
            if pData.Type == "Beam" and freshData.BeamProps then
                local vb = pData.VisualPart
                local ap = {}
                for name, sequence in pairs(freshData.BeamProps) do
                    if sequence then
                        if GraphMod.IsStatic(sequence) then
                            if vb then
                                vb[name] = GraphMod.GetStaticValue(sequence, vb[name])
                            end
                        else
                            ap[name] = { Sequence = sequence, Seed = GraphMod.GenerateSeed(sequence) }
                        end
                    end
                end
                pData.AnimatedProps = ap
                if vb then
                    pData._baseWidth0 = vb.Width0
                    pData._baseWidth1 = vb.Width1
                    pData._baseCurveSize0 = vb.CurveSize0
                    pData._baseCurveSize1 = vb.CurveSize1
                    pData._baseTextureLength = vb.TextureLength
                    pData._baseSegments = vb.Segments
                end
                if ap.TextureSpeed and vb then
                    vb.TextureSpeed = 0
                end
                if freshData.GraphBlender then
                    local ts, cs = GraphMod.CollectGraphStates(freshData.GraphBlender)
                    pData.TransStates = ts
                    pData.ColorStates = cs
                    local tmt = {}
                    for idx = 1, #ts - 1 do
                        tmt[idx] = GraphMod.PrecomputeMergedTimes(ts[idx].Graph, ts[idx + 1].Graph)
                    end
                    local cmt = {}
                    for idx = 1, #cs - 1 do
                        cmt[idx] = GraphMod.PrecomputeMergedColorTimes(cs[idx].Graph, cs[idx + 1].Graph)
                    end
                    pData.TransMergedTimes = tmt
                    pData.ColorMergedTimes = cmt
                    if #ts > 0 and vb then
                        vb.Transparency = ts[1].Graph
                    end
                    if #cs > 0 and vb then
                        vb.Color = cs[1].Graph
                    end
                end
            end
            if freshData.PLRange then
                pData.PLRange = freshData.PLRange
            end
            if freshData.PLBrightness then
                pData.PLBrightness = freshData.PLBrightness
            end
            if freshData.PLColor then
                pData.PLColor = freshData.PLColor
            end
        end
        -- The source's CFrame now each cycle, so a moved parent carries through. Not for
        -- Lightning, Rocks, CameraShake or Rope: their visual is a rig or none, already
        -- refreshed.
        if
            pData.Type ~= "Lightning"
            and pData.Type ~= "Rocks"
            and pData.Type ~= "CameraShake"
            and pData.Type ~= "Rope"
            and pData.Type ~= "Distortion"
            and pData.AnimateItem
            and pData.AnimateItem.Parent
            and pData.VisualPart
            and pData.VisualPart.Parent
        then
            if pData.Type == "Model" then
                local ok, sourceCF = pcall(function()
                    return pData.AnimateItem:GetPivot()
                end)
                if ok and sourceCF then
                    pData.VisualPart:PivotTo(sourceCF)
                end
            elseif pData.AnimateItem:IsA("BasePart") then
                pData.VisualPart.CFrame = pData.AnimateItem.CFrame
            elseif pData.AnimateItem:IsA("Attachment") then
                -- The RenderTemplate is the Attachment's CHILD: identity keeps it
                -- parent-local.
                pData.VisualPart.CFrame = CFrame.new()
            end
        end
        -- Nested emits fire again each cycle (theirs are finite); nested-driven, so
        -- earlier cycles' keep flying.
        if pData.AnimateItem and pData.VisualPart and pData.VisualPart.Parent then
            -- Later cycles' children stay in the same chain.
            local replayCtx = { ChainCtx = pData.EventChainCtx, _playToken = pData._playToken }
            if pData.Type == "Lightning" or pData.Type == "Rocks" or pData.Type == "Rope" then
                -- Rig copies are stripped (copyBare): nested emitters fire from the
                -- source RenderTemplate.
                local freshLn = self:GetData(pData.AnimateItem)
                if freshLn and freshLn.RenderTemplate then
                    NestedEmitMod.walk(
                        self,
                        freshLn.RenderTemplate,
                        pData.VisualPart,
                        pData._nestedAlive,
                        replayCtx,
                        pData._scaleNode or pData.ParentScale
                    )
                end
            elseif pData.Type == "Part" or pData.Type == "Attachment" or pData.Type == "Model" then
                -- One marked during the play (Fix run mid-loop) wakes with this cycle.
                AtRest.wake(pData.VisualPart)
                -- The live RenderTemplate is both source and link.
                NestedEmitMod.walk(
                    self,
                    pData.VisualPart,
                    pData.VisualPart,
                    pData._nestedAlive,
                    replayCtx,
                    pData._scaleNode or pData.ParentScale
                )
            end
        end
        self:_fireAnimateCycleRestartEvents(pData)
    end

    -- AnimateLoop refresh of the non-spatial fields.
    function Particle:_refreshAnimateNonSpatial(pData, freshData)
        if not freshData then
            return
        end
        if freshData.EmissionDirection then
            pData.EmissionDirection = freshData.EmissionDirection
        end
        if freshData.Orientation then
            pData.Orientation = freshData.Orientation
        end
        if freshData.ZOffset ~= nil then
            pData.ZOffset = freshData.ZOffset
        end
        if freshData.RotOrder then
            pData.RotOrder = freshData.RotOrder
        end
        if freshData.PartLife ~= nil then
            pData.PartLife = freshData.PartLife
        end
        DecalLayersMod.refresh(pData, freshData)
        MeshFramesMod.refresh(pData, freshData)
        -- One of these is set, by type.
        local tsG = freshData.Timescale or freshData.BeamTimescale or freshData.AtmTimescale or freshData.PLTimescale
        if tsG and pData.Graphs then
            pData.Graphs.Timescale = tsG
            pData.Seeds.Timescale = GraphMod.GenerateSeed(tsG)
        end
        if freshData.ParticleData and freshData.ParticleData.SpreadAngle then
            local sa = freshData.ParticleData.SpreadAngle
            local rx, ry = 0, 0
            if sa.X > 0 or sa.Y > 0 then
                rx = (math.random() * 2 - 1) * sa.X
                ry = (math.random() * 2 - 1) * sa.Y
            end
            pData.SpreadRotation = CFrame.Angles(math.rad(rx), math.rad(ry), 0)
        end
    end
end
