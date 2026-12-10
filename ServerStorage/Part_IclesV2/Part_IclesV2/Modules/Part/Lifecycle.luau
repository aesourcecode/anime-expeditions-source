--[[
    Qwinkle's Part-Icles runtime, by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script in this module: free in your own experiences,
    no redistribution, resale or repackaging; monetized experiences credit Qwinkle's Part-Icles.
]]

--[[
    Lifecycle mixin  -  cancelAnimation, Disable, SoftDisable, EmitAnimate, EnableEmit, Enable.
    Each EnableEmit bumps the `_emitGen` attribute; its delayed closures stop once it has moved on.
]]

local Selection = game:GetService("Selection")
local RunService = game:GetService("RunService")
local IS_STUDIO = RunService:IsStudio()
-- Selection:Get works only in a plugin.
local IS_PLUGIN = pcall(function()
    return Selection:Get()
end)
-- On clients the loop resumes on PreRender, after attachments have moved this frame, so a
-- Trail's first sample reads the clean spawn pose; servers have only Heartbeat.
local LOOP_YIELD_EVENT = RunService:IsClient() and RunService.PreRender or RunService.Heartbeat
local TypeRegistry = require(script.Parent.TypeRegistry)
local ParticlesMod = require(script.Parent.Particles)
local Events = require(script.Parent.Events)
local EvenCycle = require(script.Parent.EvenCycle)
local EngineAttr = require(script.Parent.EngineAttr)
local Log = require(script.Parent.Log)
local DecalLayersMod = require(script.Parent.DecalLayers)
local MeshFramesMod = require(script.Parent.MeshFrames)
local AtRest = require(script.Parent.AtRest)
local Drive = require(script.Parent.Container.Drive)

return function(Particle)
    -- Cancels an Animate cycle in progress: restores the pose, removes it from
    -- ActiveEmits. A Beam restores from its snapshot.
    local function cancelAnimation(self, item)
        local existing = self.ActiveAnimates[item]
        if not existing then
            return
        end
        -- The snapshot first: the other order shows one frame of the last cycle's look at
        -- the start pose.
        if
            (existing.Type == "Beam" or existing.Type == "Highlight" or existing.Type == "TrailEmitter")
            and existing.VisualPart
            and existing.VisualPart.Parent
        then
            local snap = existing.BeamSnapshot or existing.HighlightSnapshot or existing.TrailEmitterSnapshot
            if snap then
                pcall(function()
                    for name, value in pairs(snap) do
                        existing.VisualPart[name] = value
                    end
                end)
            end
            existing.VisualPart.Enabled = false
        end
        if existing.InitialAnchorCF and existing.VisualPart and existing.VisualPart.Parent then
            if existing.Type == "Model" then
                existing.VisualPart:PivotTo(existing.InitialAnchorCF)
                if existing.InitialScale then
                    pcall(function()
                        existing.VisualPart:ScaleTo(existing.InitialScale)
                    end)
                end
            elseif existing.Type ~= "Beam" then
                existing.VisualPart.CFrame = existing.InitialAnchorCF
            end
        end
        -- The live RenderTemplate's Beams and Lights go off with the play (AtRest;
        -- mirrors finishAnimate).
        if
            (existing.Type == "Part" or existing.Type == "Attachment" or existing.Type == "Model")
            and existing.VisualPart
            and existing.VisualPart.Parent
        then
            AtRest.rest(existing.VisualPart)
        end
        -- Part and Attachment hide by Transparency 1, as finishAnimate does.
        if
            (existing.Type == "Part" or existing.Type == "Attachment")
            and existing.VisualPart
            and existing.VisualPart.Parent
        then
            DecalLayersMod.restore(existing)
            MeshFramesMod.restore(existing)
            pcall(function()
                existing.VisualPart.Transparency = 1
                if existing.HasDecal then
                    local d = existing.VisualPart:FindFirstChildOfClass("Decal")
                    if d then
                        d.Transparency = 1
                    end
                end
            end)
        end
        if
            (
                existing.Type == "Screen"
                or existing.Type == "ImageLabel"
                or existing.Type == "Lightning"
                or existing.Type == "Rocks"
                or existing.Type == "Rope"
            ) and existing.VisualPart
        then
            -- Lightning, Rocks and Rope animate a copy: nothing of the source to restore.
            pcall(function()
                existing.VisualPart:Destroy()
            end)
            if existing._impactDisk then
                pcall(function()
                    existing._impactDisk:Destroy()
                end)
            end
        end
        self:_reclaimPData(existing)
        for idx = #self.ActiveEmits, 1, -1 do
            if self.ActiveEmits[idx] == existing then
                local n = #self.ActiveEmits
                if idx < n then
                    self.ActiveEmits[idx] = self.ActiveEmits[n]
                end
                self.ActiveEmits[n] = nil
                break
            end
        end
        self.ActiveAnimates[item] = nil
    end

    -- For Particle:Deactivate.
    function Particle:_cancelAnimation(item)
        cancelAnimation(self, item)
    end

    -- Stops new emission. hard: Animate sources restored now and raw descendants cut off;
    -- soft: they are switched off and live particles finish. cancelAnimation before
    -- cfg.Enabled.
    local function haltEmission(self, item, hard)
        if Particle.ActiveLoops[item] then
            task.cancel(Particle.ActiveLoops[item])
            Particle.ActiveLoops[item] = nil
        end
        local chainBucket = Particle.ActiveChainLoops[item]
        if chainBucket then
            for _, t in ipairs(chainBucket) do
                pcall(task.cancel, t)
            end
            Particle.ActiveChainLoops[item] = nil
        end
        EngineAttr.write(item, "AnimateLoop", false)
        local gen = (item:GetAttribute("_emitGen") or 0) + 1
        EngineAttr.write(item, "_emitGen", gen)
        if hard then
            cancelAnimation(self, item)
        end
        local config = TypeRegistry.getConfig(item)
        if config then
            EngineAttr.write(config, "Enabled", false)
        end
        EngineAttr.write(item, "_PartIclePlaying", nil)
        -- The even spread's cycle starts over (descendants clear theirs below).
        EvenCycle.clear(self._evenCycleStore, item:GetAttribute("_EvenCycleId") or item)
        for _, desc in ipairs(item:GetDescendants()) do
            if desc:GetAttribute("Transformed") then
                if hard then
                    self:Disable(desc)
                else
                    self:SoftDisable(desc)
                end
            elseif TypeRegistry.isInsideRenderTemplate(desc, item) then
                -- The RenderTemplate's natives are the copies' template; Transform and
                -- AtRest own them.
            elseif desc:IsA("ParticleEmitter") or desc:IsA("Trail") then
                if hard then
                    ParticlesMod.CancelNative(desc)
                else
                    pcall(function()
                        desc.Enabled = false
                    end)
                end
            elseif desc:IsA("Beam") or desc:IsA("Highlight") then
                pcall(function()
                    desc.Enabled = false
                end)
            end
        end
    end

    -- Hard stop: emission and every live copy now. One undo step in Studio.
    function Particle:Disable(item)
        if not item then
            return
        end
        -- Inside the step (an event's Module): queued, so the sweep cannot pull entries
        -- from under it.
        if self._inStep then
            self._afterStep = self._afterStep or {}
            table.insert(self._afterStep, function()
                self:Disable(item)
            end)
            return
        end
        local CHS = IS_PLUGIN and game:GetService("RunService"):IsEdit() and game:GetService("ChangeHistoryService")
            or nil
        if CHS then
            CHS:SetWaypoint("Part-Icles: Before Disable")
        end
        haltEmission(self, item, true)
        -- A Reactor's play may be dormant, off the active list: it is put back by name
        -- (Reactor/init).
        if Particle._isReactor(item) then
            self:RestoreReactor(item)
        end
        -- Copies that became Reactors are on no list the sweep reads (Reactor/HandOver).
        self:_endReacted(item, nil)
        -- Backwards, as removal swaps and pops; _releaseOrDestroy pools what it can.
        local active = self.ActiveEmits
        for idx = #active, 1, -1 do
            local pData = active[idx]
            if pData and pData._sourceItem == item then
                if pData.VisualPart and pData.VisualPart.Parent then
                    self:_releaseOrDestroy(pData, pData.VisualPart)
                end
                self:_reclaimPData(pData)
                -- _releaseOrDestroy may already have removed an Animate entry.
                if active[idx] == pData then
                    local n = #active
                    if idx < n then
                        active[idx] = active[n]
                    end
                    active[n] = nil
                end
            end
        end
        -- Lingering copies end early; _lingerCounted guards the count.
        if self._lingerByItem and self._lingerByItem[item] then
            for _, visualPart in ipairs(self._lingerByItem[item]) do
                if visualPart then
                    local counted = false
                    pcall(function()
                        counted = visualPart:GetAttribute("_lingerCounted") == true
                    end)
                    if counted then
                        self._lingerVisualCount = math.max(0, (self._lingerVisualCount or 0) - 1)
                        EngineAttr.write(visualPart, "_lingerCounted", nil)
                    end
                    if visualPart.Parent then
                        pcall(function()
                            visualPart:Destroy()
                        end)
                    end
                end
            end
            self._lingerByItem[item] = nil
        end
        if CHS then
            CHS:SetWaypoint("Part-Icles: Disable")
        end
    end

    -- Soft stop: no new emission; live copies finish their Lifetime.
    function Particle:SoftDisable(item)
        if not item then
            return
        end
        local CHS = IS_PLUGIN and game:GetService("RunService"):IsEdit() and game:GetService("ChangeHistoryService")
            or nil
        if CHS then
            CHS:SetWaypoint("Part-Icles: Before Soft Disable")
        end
        haltEmission(self, item, false)
        if CHS then
            CHS:SetWaypoint("Part-Icles: Soft Disable")
        end
    end

    -- One Animate cycle: a 3D item animates in place, a screen type plays a single copy.
    function Particle:EmitAnimate(item, link, emitCtx)
        self:_warnIfNotActivated("EmitAnimate")
        local isCloneAnimate = item:IsA("BlurEffect")
            or item:IsA("BloomEffect")
            or item:IsA("ColorCorrectionEffect")
            or item:IsA("Atmosphere")
            or item:IsA("ImageLabel")
            or Particle._isLightning(item)
            or Particle._isCameraShake(item)
            or Particle._isRocks(item)
            or Particle._isRope(item)
            or Particle._isDistortion(item)
        if isCloneAnimate and self.ActiveAnimates[item] then
            return
        end
        cancelAnimation(self, item)
        -- The cap here, not in _registerEmit: Animate writes the live RenderTemplate
        -- before registering.
        local cap = self.MAX_ACTIVE_PARTICLES or 1000
        if #self.ActiveEmits + (self._lingerVisualCount or 0) >= cap then
            local now = os.clock()
            if now - (self._capWarnLastAt or 0) >= 1 then
                self._capWarnLastAt = now
                Log.warn(
                    ("[Part-Icles] active particle cap (%d) reached  -  new emits skipped (user Module code still runs)."):format(
                        cap
                    )
                )
            end
            return
        end
        -- A Container has no Animate: it would play its real RenderTemplate.
        if Particle._isContainer(item) then
            self:EmitContainer(item, link, emitCtx)
        -- Nor a Force, which has nothing to play in place.
        elseif Particle._isForce(item) then
            self:EmitForce(item, link, emitCtx)
        -- Nor has a Matte: its shapes are copies in its layer.
        elseif Particle._isMatte(item) then
            self:EmitMatte(item, link, emitCtx)
        elseif Particle._isReactor(item) then
            self:EmitReactor(item, link, emitCtx)
        elseif item:IsA("Beam") then
            self:EmitBeamAnimate(item, link, emitCtx)
        elseif item:IsA("Trail") and item:FindFirstChild("PartIcleProperties") then
            self:EmitTrailAnimate(item, link, emitCtx)
        elseif item:IsA("Highlight") then
            self:EmitHighlightAnimate(item, link, emitCtx)
        elseif item:IsA("Attachment") then
            self:EmitAttachmentAnimate(item, link, emitCtx)
        elseif item:IsA("Model") then
            self:EmitModelAnimate(item, link, emitCtx)
        elseif item:IsA("BlurEffect") then
            self:EmitBlurAnimate(item, link, emitCtx)
        elseif item:IsA("BloomEffect") then
            self:EmitBloomAnimate(item, link, emitCtx)
        elseif item:IsA("ColorCorrectionEffect") then
            self:EmitColorCorrectionAnimate(item, link, emitCtx)
        elseif item:IsA("Atmosphere") then
            self:EmitAtmosphereAnimate(item, link, emitCtx)
        elseif item:IsA("ImageLabel") then
            self:EmitImageLabelAnimate(item, link, emitCtx)
        elseif Particle._isLightning(item) then
            self:EmitLightningAnimate(item, link, emitCtx)
        elseif Particle._isCameraShake(item) then
            self:EmitCameraShakeAnimate(item, link, emitCtx)
        elseif Particle._isRocks(item) then
            self:EmitRocksAnimate(item, link, emitCtx)
        elseif Particle._isRope(item) then
            self:EmitRopeAnimate(item, link, emitCtx)
        elseif Particle._isDistortion(item) then
            self:EmitDistortionAnimate(item, link, emitCtx)
        elseif item:IsA("BasePart") then
            self:EmitPartAnimate(item, link, emitCtx)
        end
    end

    -- An emit by EmitCount, EmitDelay and EmitDuration; in Animate, EmitDuration bounds
    -- AnimateLoop.
    function Particle:EnableEmit(item, link, emitCtx)
        self:_warnIfNotActivated("EnableEmit")
        local emissionMode = item:GetAttribute("EmissionMode") or "Emit"
        -- No EmitCount means 1; an explicit 0 emits nothing.
        local rawEmitCount = item:GetAttribute("EmitCount")
        local emitCount = rawEmitCount == nil and 1 or rawEmitCount
        -- An event firing its target always emits at least one burst.
        if emitCount <= 0 and emitCtx and emitCtx.EventDriven then
            emitCount = 1
        end
        local emitDelay = item:GetAttribute("EmitDelay") or 0
        local emitDuration = ParticlesMod.parseDuration(item:GetAttribute("EmitDuration")) or 0
        -- Per-play overrides (EmitAt's Count, Delay, Duration) for this call only.
        local overrides = emitCtx and emitCtx.Overrides
        if overrides then
            if overrides.Count ~= nil then
                emitCount = overrides.Count
            end
            if overrides.Delay ~= nil then
                emitDelay = overrides.Delay
            end
            if overrides.Duration ~= nil then
                emitDuration = ParticlesMod.parseDuration(overrides.Duration) or 0
            end
        end
        -- Animate items at 0 / 0 still go on (AnimateLoop drives them).
        if emissionMode ~= "Animate" and emitCount <= 0 and emitDuration <= 0 then
            return
        end

        -- Not serialized by _emitGen: chain-driven, nested (one loop per parent particle,
        -- set by NestedEmit.walk) and instant bursts, which must coexist.
        local isChainDriven = emitCtx and emitCtx.ChainCtx ~= nil
        local isNestedDriven = emitCtx and emitCtx._parentAlive ~= nil
        -- EmitAt plays coexist too, each stopped by its token; Animate keeps one cycle
        -- per source.
        local isPlayDriven = emitCtx ~= nil and emitCtx._playToken ~= nil and emissionMode ~= "Animate"
        local skipGenSerialization = isChainDriven or isNestedDriven or isPlayDriven or emitDuration <= 0
        -- A top-level emit stamps _EvenCycleId on it and its nested emitters, so copies
        -- share one counter.
        if not (isChainDriven or isNestedDriven) then
            EvenCycle.ensureIds(item)
        end
        local startGen
        if not skipGenSerialization then
            startGen = (item:GetAttribute("_emitGen") or 0) + 1
            EngineAttr.write(item, "_emitGen", startGen)
        end
        -- Closures past an Activate or Deactivate stop.
        local engineGen = self._engineGen or 0
        local function genStillCurrent()
            if self.Connection == nil then
                return false
            end
            if (self._engineGen or 0) ~= engineGen then
                return false
            end
            if not item.Parent then
                return false
            end
            if not skipGenSerialization and (item:GetAttribute("_emitGen") or 0) ~= startGen then
                return false
            end
            -- The parent particle ended.
            if emitCtx and emitCtx._parentAlive and not emitCtx._parentAlive[1] then
                return false
            end
            -- PlayHandle:Disable.
            if emitCtx and emitCtx._playToken and emitCtx._playToken.Alive == false then
                return false
            end
            return true
        end

        if emissionMode == "Animate" then
            local function doAnimate()
                if not genStillCurrent() then
                    return
                end
                if emitDuration > 0 then
                    EngineAttr.write(item, "AnimateLoop", true)
                    task.delay(emitDuration, function()
                        -- Its own guard: the window must close even after a nested parent
                        -- died, or AnimateLoop stays on.
                        if self.Connection == nil or (self._engineGen or 0) ~= engineGen or not item.Parent then
                            return
                        end
                        if not skipGenSerialization and (item:GetAttribute("_emitGen") or 0) ~= startGen then
                            return
                        end
                        if item:GetAttribute("AnimateLoop") then
                            EngineAttr.write(item, "AnimateLoop", false)
                        end
                    end)
                end
                self:EmitAnimate(item, link, emitCtx)
            end
            if emitDelay > 0 then
                task.delay(emitDelay, doAnimate)
            else
                doAnimate()
            end
            return
        end

        local config = TypeRegistry.getConfig(item)

        local function doEmit()
            if not genStillCurrent() then
                return
            end
            -- The cycle advances once per burst, offsetting every particle's even spread
            -- (_EvenCycleId's counter).
            local hasPosEven, hasRotEven = EvenCycle.evenFlags(config)
            local cyPI, cyPN, cyRI, cyRN = 1, 0, 1, 0
            if hasPosEven or hasRotEven then
                local cycleKey = item:GetAttribute("_EvenCycleId") or item
                local currentRate = (config and config:GetAttribute("Rate")) or 10
                cyPI, cyPN, cyRI, cyRN =
                    EvenCycle.advance(self._evenCycleStore, cycleKey, config, currentRate, hasPosEven, hasRotEven)
            end
            for i = 1, emitCount do
                self:Emit(item, link, Events.withEvenOffset(emitCtx, i, emitCount, cyPI, cyPN, cyRI, cyRN))
            end
            if emitDuration > 0 then
                if isChainDriven or isNestedDriven or isPlayDriven then
                    -- Chain, nested or play driven: a parallel loop; cfg.Enabled (the
                    -- user's switch) is left alone.
                    self:Enable(item, link, emitDuration, emitCtx)
                else
                    -- A user's duration emit: Enabled on, as a normal Enable;
                    -- _PartIclePlaying stops another runtime copy auto-enabling it.
                    EngineAttr.write(item, "_PartIclePlaying", true)
                    if config then
                        EngineAttr.write(config, "Enabled", true)
                    end
                    self:Enable(item, link, emitDuration, emitCtx)
                    task.delay(emitDuration, function()
                        if not genStillCurrent() then
                            return
                        end
                        if config and config.Parent then
                            EngineAttr.write(config, "Enabled", false)
                        end
                        EngineAttr.write(item, "_PartIclePlaying", nil)
                    end)
                end
            end
        end

        if emitDelay > 0 then
            task.delay(emitDelay, doEmit)
        else
            doEmit()
        end
    end

    -- Emits continuously until the duration ends, Enabled goes off, the parent ends or
    -- the engine restarts. Animate sets AnimateLoop and plays EmitAnimate.
    function Particle:Enable(item, link, duration, emitCtx)
        self:_warnIfNotActivated("Enable")
        local data = self:GetData(item)
        if not data then
            return
        end
        local emissionMode = item:GetAttribute("EmissionMode") or "Emit"
        if emissionMode == "Animate" then
            EngineAttr.write(item, "AnimateLoop", true)
            self:EmitAnimate(item, link, emitCtx)
            return
        end
        local loopDuration = duration or math.huge
        local config = TypeRegistry.getConfig(item)
        -- Chain and nested loops run in parallel (their own bucket); a user's loop
        -- replaces the last.
        local isChainDriven = emitCtx and emitCtx.ChainCtx ~= nil
        local isNestedDriven = emitCtx and emitCtx._parentAlive ~= nil
        -- An EmitAt play runs in parallel too; its PlayHandle stops it (token.Alive,
        -- token.Loops).
        local playToken = emitCtx and emitCtx._playToken
        local isPlayDriven = playToken ~= nil
        local isParallel = isChainDriven or isNestedDriven or isPlayDriven
        local engineGenAtStart = self._engineGen or 0
        local function loopBody()
            local startTime = os.clock()
            local emitAccum = 0 -- sub-frame Rate carry
            -- The even spread's cycle, shared with bursts and nested emits by
            -- _EvenCycleId; reset by Disable. Its sign is the direction.
            local cycleKey = item:GetAttribute("_EvenCycleId") or item
            while true do
                if isParallel and (self._engineGen or 0) ~= engineGenAtStart then
                    break
                end
                -- This parent particle ended (each parent's emit has its own
                -- _parentAlive).
                if isNestedDriven and emitCtx._parentAlive and not emitCtx._parentAlive[1] then
                    break
                end
                if isPlayDriven and not playToken.Alive then
                    break
                end
                if not item or not item.Parent then
                    if not isParallel then
                        Particle.ActiveLoops[item] = nil
                    end
                    break
                end
                if os.clock() - startTime >= loopDuration then
                    if not isParallel then
                        Particle.ActiveLoops[item] = nil
                    end
                    break
                end
                if not isParallel and not data.CheckEnabled() then
                    Particle.ActiveLoops[item] = nil
                    break
                end
                local dt = LOOP_YIELD_EVENT:Wait()
                -- After the yield the parent or the engine may have ended.
                if isParallel and (self._engineGen or 0) ~= engineGenAtStart then
                    break
                end
                if isNestedDriven and emitCtx._parentAlive and not emitCtx._parentAlive[1] then
                    break
                end
                if isPlayDriven and not playToken.Alive then
                    break
                end
                -- Paused while Studio is out of focus; in a game this always passes.
                if IS_STUDIO and IS_PLUGIN and not Particle._focused then
                    local sel = Selection:Get()
                    if #sel == 0 or (Particle._unfocusedAt > 0 and os.clock() - Particle._unfocusedAt > 600) then
                        emitAccum = 0
                        continue
                    end
                end
                -- Under a Container: its Rate graph thins the stream, its Timescale runs
                -- the stream's clock (Container/Drive.stream).
                local currentRate, streamDt =
                    Drive.stream(emitCtx and emitCtx._containerDrive, config and config:GetAttribute("Rate") or 10, dt)
                if currentRate <= 0 then
                    emitAccum = 0
                    continue
                end
                local interval = 1 / currentRate
                emitAccum = emitAccum + streamDt
                local hasPosEven = (data.PosXEven or data.PosYEven or data.PosZEven) == true
                local hasRotEven = (data.RotXEven or data.RotYEven or data.RotZEven) == true
                -- Emit Type Burst (EmitMode, as on a native emitter): each interval emits
                -- EmitCount; read every frame, so an edit shows at once.
                local burstCount = 1
                if item:GetAttribute("EmitMode") == "Burst" then
                    burstCount = math.max(tonumber(item:GetAttribute("EmitCount")) or 1, 1)
                end
                while emitAccum >= interval do
                    emitAccum = emitAccum - interval
                    if burstCount > 1 then
                        local cyPI, cyPN, cyRI, cyRN = 1, 0, 1, 0
                        if hasPosEven or hasRotEven then
                            cyPI, cyPN, cyRI, cyRN = EvenCycle.advance(
                                self._evenCycleStore,
                                cycleKey,
                                config,
                                currentRate,
                                hasPosEven,
                                hasRotEven
                            )
                        end
                        for burstIndex = 1, burstCount do
                            self:Emit(
                                item,
                                link,
                                Events.withEvenOffset(emitCtx, burstIndex, burstCount, cyPI, cyPN, cyRI, cyRN)
                            )
                        end
                    elseif hasPosEven or hasRotEven then
                        -- One particle per emission: the cycle is pure offset.
                        local cyPI, cyPN, cyRI, cyRN = EvenCycle.advance(
                            self._evenCycleStore,
                            cycleKey,
                            config,
                            currentRate,
                            hasPosEven,
                            hasRotEven
                        )
                        self:Emit(item, link, Events.withEvenOffset(emitCtx, 1, 1, cyPI, cyPN, cyRI, cyRN))
                    else
                        self:Emit(item, link, emitCtx)
                    end
                end
            end
        end
        if isParallel then
            -- One bucket per item so Disable can cancel it; the task removes its entry
            -- when done.
            local chainTask = task.spawn(function()
                loopBody()
                local selfThread = coroutine.running()
                local bucket = Particle.ActiveChainLoops[item]
                if not bucket then
                    return
                end
                for i = #bucket, 1, -1 do
                    if bucket[i] == selfThread then
                        table.remove(bucket, i)
                        break
                    end
                end
                if #bucket == 0 then
                    Particle.ActiveChainLoops[item] = nil
                end
            end)
            local bucket = Particle.ActiveChainLoops[item]
            if not bucket then
                bucket = {}
                Particle.ActiveChainLoops[item] = bucket
            end
            table.insert(bucket, chainTask)
            -- So PlayHandle:Disable / SoftDisable cancel exactly this task.
            if isPlayDriven then
                table.insert(playToken.Loops, chainTask)
            end
        else
            if Particle.ActiveLoops[item] then
                task.cancel(Particle.ActiveLoops[item])
            end
            Particle.ActiveLoops[item] = task.spawn(loopBody)
        end
    end

    -- Whether the engine session is the same (delayed closures stop otherwise).
    function Particle:_makeAliveCheck()
        local engineGen = self._engineGen or 0
        return function()
            return self.Connection ~= nil and (self._engineGen or 0) == engineGen
        end
    end

    -- An AnimateLoop restart: OnHit seeded again, OnEmit fired (EmitIndex nil).
    function Particle:_fireAnimateCycleRestartEvents(pData)
        if pData.Events and pData.Events.OnHit then
            pData.LastHitCheckPos = Events.getWorldPosition(pData)
            pData.LastHitCheckTime = nil
        end
        if pData.Events and pData.Events.OnEmit then
            local payload =
                Events.makePayload(self, pData, "OnEmit", { ChainCtx = pData.EventChainCtx, EmitIndex = nil })
            Events.fire(self, pData, "OnEmit", pData.EventChainCtx, payload)
        end
    end

    -- Kill only flags; the step's death branch removes or restores (PartLife 0: at once).
    -- Animate also switches off AnimateLoop and Enabled so the death goes to the animate
    -- finish.
    function Particle:_killParticle(pData, opts)
        opts = opts or {}
        pData._killedManually = true
        pData._fireOnDeathOverride = opts.fireOnDeath == true
        pData._forceDead = true
        pData.PartLife = 0
        if pData.IsAnimate then
            local source = pData._sourceItem
            if source then
                pcall(function()
                    EngineAttr.write(source, "AnimateLoop", false)
                    -- Enabled lives on the Configuration.
                    local cfg = TypeRegistry.getConfig(source)
                    if cfg then
                        EngineAttr.write(cfg, "Enabled", false)
                    end
                end)
            end
        end
    end
end
