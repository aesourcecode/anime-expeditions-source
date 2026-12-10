--[[
    Qwinkle's Part-Icles runtime, by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script in this module: free in your own experiences,
    no redistribution, resale or repackaging; monetized experiences credit Qwinkle's Part-Icles.
]]

--[[
    Engine mixin  -  the per-frame step, Activate, Deactivate, GetFolder, GetPoolFolder.
    On clients (Studio included) the step runs on the render step after the camera and characters,
    so welded links read this frame's pose; on servers, on Heartbeat.
]]

local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local EventsMod = require(script.Parent.Events)
local EventsCollision = require(script.Parent.EventsCollision)
local Pool = require(script.Parent.Pool)
local CameraShakeApply = require(script.Parent.CameraShake.Apply)
local VisualHost = require(script.Parent.VisualHost)
local RollLock = require(script.Parent.RollLock)
local EngineAttr = require(script.Parent.EngineAttr)
-- After the shake's write, so the plane rides the shaken camera.
local DistortionCanvas = require(script.Parent.Distortion.Canvas)
local Log = require(script.Parent.Log)
local DecalLayersMod = require(script.Parent.DecalLayers)
local MeshFramesMod = require(script.Parent.MeshFrames)
local AtRest = require(script.Parent.AtRest)

-- Render step names carry a token per module: the plugin's engine and a game's can share
-- a client, and unbinding a name removes every binding of it.
local _bindSerial = 0
local _instanceToken = tostring({}):match("0x(%x+)") or tostring(math.random(1e9))

return function(Particle)
    -- Connects the per-frame step.
    function Particle:Activate()
        if self.Connection then
            return
        end

        -- Closures from an earlier session see the new gen and stop.
        self._engineGen = (self._engineGen or 0) + 1

        self._notActivatedWarned = false

        -- Focus listeners, on clients.
        if RunService:IsClient() then
            if not self._focusConn then
                self._focusConn = UIS.WindowFocused:Connect(function()
                    self._focused = true
                    self._unfocusedAt = 0
                end)
            end
            if not self._blurConn then
                self._blurConn = UIS.WindowFocusReleased:Connect(function()
                    self._focused = false
                    self._unfocusedAt = os.clock()
                end)
            end
        end

        -- Pins the textures of PreloadTexture items already in the scene.
        for _, service in ipairs({
            workspace,
            game:GetService("Lighting"),
            game:GetService("ReplicatedStorage"),
            game:GetService("StarterGui"),
            game:GetService("StarterPack"),
            game:GetService("ReplicatedFirst")
        }) do
            pcall(function()
                self:Preload(service, false)
            end)
        end

        local step = function(dt)
            EventsMod.tickFrame()
            -- Before the early return, so idle pools still expire.
            local currentTime = os.clock()
            Pool.tick(currentTime)
            -- Carriers follow their anchors before any particle reads its parent's frame.
            VisualHost.tick()
            local emits = self.ActiveEmits
            -- Before the early return: the frame after the last shake ends removes its
            -- offset.
            if #emits == 0 then
                CameraShakeApply.applyFrame()
                DistortionCanvas.applyFrame()
                return
            end
            local camPos
            do
                local cam = workspace.CurrentCamera
                if cam then
                    camPos = cam.CFrame.Position
                end
            end
            -- Before the walk: a play a Force has reached leaves ActiveEmits here
            -- (Reactor/HandOver).
            self:_handOverReached(currentTime)
            -- A Disable from inside the loop (an event's Module) waits for _afterStep.
            self._inStep = true
            local i = 1

            while i <= #emits do
                local pData = emits[i]
                -- Killed (payload.Kill), or the parent copy it belongs to has ended
                -- (pData._parentAlive).
                local isDead = pData._forceDead == true or (pData._parentAlive ~= nil and not pData._parentAlive[1])
                -- Tells whether Update advanced the step.
                local prevStep = pData.CurrentStep

                if not isDead then
                    if pData.Type == "Part" then
                        isDead = self:UpdatePart(pData, dt, currentTime)
                    elseif pData.Type == "Beam" then
                        isDead = self:UpdateBeam(pData, dt, currentTime)
                    elseif pData.Type == "PointLight" then
                        isDead = self:UpdatePointLight(pData, dt, currentTime)
                    elseif pData.Type == "Highlight" then
                        isDead = self:UpdateHighlight(pData, dt, currentTime)
                    elseif pData.Type == "TrailEmitter" then
                        isDead = self:UpdateTrail(pData, dt, currentTime)
                    elseif pData.Type == "Attachment" then
                        isDead = self:UpdateAttachment(pData, dt, currentTime)
                    elseif pData.Type == "Model" then
                        isDead = self:UpdateModel(pData, dt, currentTime)
                    elseif pData.Type == "Screen" then
                        isDead = self:UpdateScreen(pData, dt, currentTime)
                    elseif pData.Type == "ImageLabel" then
                        isDead = self:UpdateImageLabel(pData, dt, currentTime)
                    elseif pData.Type == "Lightning" then
                        isDead = self:UpdateLightning(pData, dt, currentTime)
                    elseif pData.Type == "CameraShake" then
                        isDead = self:UpdateCameraShake(pData, dt, currentTime)
                    elseif pData.Type == "Sound" then
                        isDead = self:UpdateSound(pData, dt, currentTime)
                    elseif pData.Type == "Rocks" then
                        isDead = self:UpdateRocks(pData, dt, currentTime)
                    elseif pData.Type == "Rope" then
                        isDead = self:UpdateRope(pData, dt, currentTime)
                    elseif pData.Type == "Distortion" then
                        isDead = self:UpdateDistortion(pData, dt, currentTime)
                    elseif pData.Type == "Container" then
                        isDead = self:UpdateContainer(pData, dt, currentTime)
                    elseif pData.Type == "Force" then
                        isDead = self:UpdateForce(pData, dt, currentTime)
                    elseif pData.Type == "Matte" then
                        isDead = self:UpdateMatte(pData, dt, currentTime)
                    elseif pData.Type == "Reactor" then
                        isDead = self:UpdateReactor(pData, dt, currentTime)
                    end
                end

                -- Not for the dead. _postUpdateCF is the frame Orientation and ZOffset
                -- lay over, refreshed when Update or the link moved it; Reactor/Momentum
                -- reads it too.
                if not isDead then
                    if pData.Link then
                        self:ReapplyLink(pData)
                    end
                    -- After Update, so gravity's torque composes after the step's
                    -- rotation.
                    local t = pData.Type
                    if
                        pData._settleEngaged
                        and not pData._collisionStopped
                        and (t == "Part" or t == "Model" or t == "Attachment")
                    then
                        EventsCollision.applySettle(pData, dt)
                    end
                    -- Only these types have a CFrame to keep.
                    if
                        (t == "Part" or t == "Model" or t == "Attachment")
                        and (pData.Link or pData.CurrentStep ~= prevStep)
                    then
                        pData._postUpdateCF = (t == "Model") and pData.VisualPart:GetPivot() or pData.VisualPart.CFrame
                    end
                    if pData.Orientation and pData.Orientation ~= "None" then
                        self:ApplyOrientation(pData, dt, camPos)
                    end
                    if pData.ZOffset and pData.ZOffset ~= 0 then
                        self:ApplyZOffset(pData, camPos)
                    end
                end

                -- OnHit's ray after every CFrame write, so it matches what is drawn; on
                -- the death frame too.
                EventsMod.afterUpdate(self, pData, isDead, currentTime)

                if isDead then
                    -- OnDeath before the removal or the replay.
                    self:_fireOnDeath(pData)
                    if pData.IsAnimate then
                        -- A soft-disabled play finishes its cycle without replaying.
                        local playStopped = pData._playToken ~= nil and pData._playToken.Alive == false
                        if
                            not playStopped
                            and pData.AnimateItem
                            and pData.AnimateItem.Parent
                            and pData.AnimateItem:GetAttribute("AnimateLoop")
                        then
                            self:_replayAnimateCycle(pData, currentTime)
                            i += 1
                        else
                            -- An Animate play ends: PartLife holds its last frame that
                            -- long.
                            local visualPart = pData.VisualPart
                            local pType = pData.Type
                            local initialAnchorCF = pData.InitialAnchorCF
                            local initialScale = pData.InitialScale
                            local hasDecal = pData.HasDecal
                            local animateItem = pData.AnimateItem
                            local partLife = pData.PartLife or 0
                            local isSharedRT = self:_isLiveRTAnimate(pData)
                            -- Each cycle bumps _animateFinishGen; an older cycle's finish
                            -- stops.
                            local finishGen
                            if animateItem then
                                finishGen = (animateItem:GetAttribute("_animateFinishGen") or 0) + 1
                                EngineAttr.write(animateItem, "_animateFinishGen", finishGen)
                            end
                            local function finishAnimate()
                                if not visualPart or not visualPart.Parent then
                                    return
                                end
                                if isSharedRT and animateItem and self.ActiveAnimates[animateItem] then
                                    return
                                end
                                if
                                    animateItem
                                    and animateItem.Parent
                                    and finishGen
                                    and animateItem:GetAttribute("_animateFinishGen") ~= finishGen
                                then
                                    return
                                end
                                -- OnDestruction just before the visual goes; a replay
                                -- never reaches here.
                                self:_fireOnDestruction(pData, visualPart)
                                if initialAnchorCF then
                                    if pType == "Model" then
                                        pcall(function()
                                            visualPart:PivotTo(initialAnchorCF)
                                        end)
                                        if initialScale then
                                            pcall(function()
                                                visualPart:ScaleTo(initialScale)
                                            end)
                                        end
                                    else
                                        pcall(function()
                                            visualPart.CFrame = initialAnchorCF
                                        end)
                                    end
                                end
                                if
                                    pType == "Screen"
                                    or pType == "ImageLabel"
                                    or pType == "Lightning"
                                    or pType == "Rocks"
                                    or pType == "Rope"
                                then
                                    pcall(function()
                                        visualPart:Destroy()
                                    end)
                                elseif pType == "Beam" or pType == "Highlight" or pType == "TrailEmitter" then
                                    local snap = pData.BeamSnapshot
                                        or pData.HighlightSnapshot
                                        or pData.TrailEmitterSnapshot
                                    if snap then
                                        pcall(function()
                                            for k, v in pairs(snap) do
                                                visualPart[k] = v
                                            end
                                        end)
                                    end
                                    pcall(function()
                                        visualPart.Enabled = false
                                    end)
                                else
                                    DecalLayersMod.restore(pData)
                                    MeshFramesMod.restore(pData)
                                    AtRest.rest(visualPart)
                                    pcall(function()
                                        visualPart.Transparency = 1
                                        if hasDecal then
                                            local d = visualPart:FindFirstChildOfClass("Decal")
                                            if d then
                                                d.Transparency = 1
                                            end
                                        end
                                        local sa = pData._initialSAColor
                                            and visualPart:FindFirstChildOfClass("SurfaceAppearance")
                                        if sa then
                                            sa.Color = pData._initialSAColor
                                        end
                                        if pData._initialPartColor and visualPart:IsA("BasePart") then
                                            visualPart.Color = pData._initialPartColor
                                        end
                                    end)
                                end
                            end
                            -- Cleared before finishAnimate runs.
                            self.ActiveAnimates[animateItem] = nil
                            if partLife > 0 then
                                task.delay(partLife, finishAnimate)
                            else
                                finishAnimate()
                            end
                            self:_reclaimPData(pData)
                            -- A cancelAnimation from inside the loop may already have
                            -- removed it.
                            if emits[i] == pData then
                                local n = #emits
                                if i < n then
                                    emits[i] = emits[n]
                                end
                                emits[n] = nil
                            end
                        end
                    else
                        -- An ordinary play: OnDestruction just before its visual goes,
                        -- now or after the linger.
                        local visualPart = pData.VisualPart
                        if pData.PartLife and pData.PartLife > 0 then
                            -- Lingering: Disable can end it early (_lingerByItem); it
                            -- counts toward the cap once.
                            local source = pData._sourceItem
                            if source and visualPart then
                                self._lingerByItem = self._lingerByItem or {}
                                local list = self._lingerByItem[source] or {}
                                table.insert(list, visualPart)
                                self._lingerByItem[source] = list
                                pcall(function()
                                    visualPart:SetAttribute("_lingerCounted", true)
                                end)
                                self._lingerVisualCount += 1
                            end
                            -- For OnDestruction's LingerElapsed.
                            pData._lingerStartTime = os.clock()
                            task.delay(pData.PartLife, function()
                                self:_fireOnDestruction(pData, visualPart)
                                if visualPart then
                                    local counted = false
                                    pcall(function()
                                        counted = visualPart:GetAttribute("_lingerCounted") == true
                                    end)
                                    if counted then
                                        self._lingerVisualCount = math.max(0, (self._lingerVisualCount or 0) - 1)
                                        pcall(function()
                                            visualPart:SetAttribute("_lingerCounted", nil)
                                        end)
                                    end
                                    -- Back to the pool, or destroyed.
                                    self:_releaseOrDestroy(pData, visualPart)
                                end
                                if source and self._lingerByItem and self._lingerByItem[source] then
                                    local list = self._lingerByItem[source]
                                    for k = #list, 1, -1 do
                                        if list[k] == visualPart then
                                            local n = #list
                                            if k < n then
                                                list[k] = list[n]
                                            end
                                            list[n] = nil
                                        end
                                    end
                                    if #list == 0 then
                                        self._lingerByItem[source] = nil
                                    end
                                end
                            end)
                        else
                            -- PartLife 0: OnDestruction in OnDeath's frame.
                            self:_fireOnDestruction(pData, visualPart)
                            self:_releaseOrDestroy(pData, visualPart)
                        end
                        self:_reclaimPData(pData)
                        -- A cancelAnimation from inside the loop may already have removed
                        -- it.
                        if emits[i] == pData then
                            local n = #emits
                            if i < n then
                                emits[i] = emits[n]
                            end
                            emits[n] = nil
                        end
                    end
                else
                    i += 1
                end
            end

            self._inStep = false
            local queued = self._afterStep
            if queued then
                self._afterStep = nil
                for _, fn in ipairs(queued) do
                    local ok, err = pcall(fn)
                    if not ok then
                        Log.warn("[Part-Icles] deferred Disable failed: " .. tostring(err))
                    end
                end
            end

            -- One camera write a frame, every shake summed (CameraShake/Apply).
            CameraShakeApply.applyFrame()
            DistortionCanvas.applyFrame()
            -- Last: a Matte's sheets are cut to where its shapes and the camera stand
            -- now.
            self:_placeMattes()
        end

        if RunService:IsClient() then
            -- After the camera (200) and characters (300). Links to simulated parts read
            -- the step before.
            _bindSerial += 1
            self._renderStepName = "PartIclesEngine_" .. _instanceToken .. "_" .. _bindSerial
            local ok = pcall(function()
                RunService:BindToRenderStep(self._renderStepName, Enum.RenderPriority.Last.Value + 1, step)
            end)
            if ok then
                self.Connection = "RenderStep" -- truthy sentinel; consumers only truth-check
            else
                self._renderStepName = nil
                self.Connection = RunService.RenderStepped:Connect(step)
            end
        else
            self.Connection = RunService.Heartbeat:Connect(step)
        end
        -- Shows Reactor parts an earlier session left hidden.
        self:ShowStrandedReactors()
        -- A running game cuts every Reactor's shards now; in edit mode the plugin asks
        -- per Reactor.
        if RunService:IsRunning() then
            self:PrepareReactors()
        end
    end

    -- Stops the engine: unbinds the step, ends every play, restores Animate sources,
    -- frees texture pins. Safe to call twice.
    function Particle:Deactivate()
        -- First: closures waiting from this session see the new gen and spawn nothing.
        self._engineGen = (self._engineGen or 0) + 1
        if self.Connection then
            if self._renderStepName then
                pcall(function()
                    RunService:UnbindFromRenderStep(self._renderStepName)
                end)
                self._renderStepName = nil
            elseif typeof(self.Connection) == "RBXScriptConnection" then
                self.Connection:Disconnect()
            end
            self.Connection = nil
        end
        -- Focus listeners would outlive a reload of the module.
        if self._focusConn then
            self._focusConn:Disconnect()
            self._focusConn = nil
        end
        -- Reactors hide their originals while a play runs (Reactor/Display): show them
        -- again.
        self:RestoreAllReactors()
        if self._blurConn then
            self._blurConn:Disconnect()
            self._blurConn = nil
        end
        -- The step is gone: remove the shake's offset now or the camera stays tilted.
        CameraShakeApply.reset()
        DistortionCanvas.reset()
        if self._lingerByItem then
            table.clear(self._lingerByItem)
        end
        if self._evenCycleStore then
            table.clear(self._evenCycleStore)
        end
        -- Linger closures keep counting down past this; zeroed so a quick restart is not
        -- capped.
        self._lingerVisualCount = 0
        -- The pool first, so the sweep below does not find its copies. Animate plays keep
        -- their live RenderTemplate: cancelAnimation below restores those.
        Pool.flushAll()
        for i = #self.ActiveEmits, 1, -1 do
            local pData = self.ActiveEmits[i]
            local skip = self:_isLiveRTAnimate(pData)
            if not skip and pData.VisualPart then
                Pool.dropCloneMap(pData.VisualPart)
                pcall(function()
                    pData.VisualPart:Destroy()
                end)
            end
            self:_reclaimPData(pData)
            self.ActiveEmits[i] = nil
        end
        -- A Matte's layers outlive its plays (Matte/LayerPool).
        self:_dropMatteLayers()
        -- Animate sources back to as authored.
        local animateKeys = {}
        for item in pairs(self.ActiveAnimates) do
            table.insert(animateKeys, item)
        end
        for _, item in ipairs(animateKeys) do
            pcall(function()
                self:_cancelAnimation(item)
            end)
        end
        table.clear(self.ActiveAnimates)
        for item, thread in pairs(self.ActiveLoops) do
            pcall(function()
                task.cancel(thread)
            end)
            self.ActiveLoops[item] = nil
        end
        -- Chain loops stop on the gen change too; this frees the tables.
        if self.ActiveChainLoops then
            for _, bucket in pairs(self.ActiveChainLoops) do
                for _, t in ipairs(bucket) do
                    pcall(task.cancel, t)
                end
            end
            table.clear(self.ActiveChainLoops)
        end
        -- Lock Roll's helpers live in the runtime folder VisualHost.reset destroys: their
        -- pools go first.
        RollLock.reset()
        VisualHost.reset()
        -- Anything emitted that escaped tracking: lights on their parts, lingering
        -- copies, screen effects in Lighting, ImageLabels in the ScreenHost.
        local function sweep(root)
            for _, desc in root:GetDescendants() do
                if desc:GetAttribute("_PartIcleEmit") then
                    pcall(desc.Destroy, desc)
                end
            end
        end
        sweep(workspace)
        sweep(game:GetService("Lighting"))
        local ScreenHost = require(script.Parent.ScreenHost)
        if ScreenHost.exists() then
            sweep(ScreenHost.get())
            ScreenHost.destroy()
        end
        local TexturePin = require(script.Parent.TexturePin)
        TexturePin.clear()
        -- Events' compiled Modules and their signals.
        EventsMod.cleanup()
        -- LinkService has its own step and Anchored snapshots.
        if self.LinkService and self.LinkService.Deactivate then
            pcall(function()
                self.LinkService:Deactivate()
            end)
        end
    end

    -- Under the camera on a client or in the editor (local, never saved), under Terrain
    -- on a server.
    function Particle:GetFolder()
        return VisualHost.getFolder()
    end

    -- Where idle pooled copies wait.
    function Particle:GetPoolFolder()
        return VisualHost.getPoolFolder()
    end
end
