local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local CharacterMirror = require(ReplicatedStorage.Shared.CharacterMirror)
local Types = require(script.Parent.Types)
local Utils = require(ReplicatedStorage.Shared.Utils)

local suspendIdleAnimations = require(ReplicatedStorage.Shared.AnimationIdleSuppression)

local function sanitize(root: Instance)
    for _, item in { root, table.unpack(root:GetDescendants()) } do
        for _, tag in item:GetTags() do
            item:RemoveTag(tag)
        end
        if item:IsA("LuaSourceContainer") or item:IsA("ProximityPrompt") or item:IsA("ClickDetector") then
            item:Destroy()
        elseif item:IsA("BasePart") then
            item.CanCollide = false
            item.CanTouch = false
            item.CanQuery = false
            item.Massless = true
            item.Anchored = false
        end
    end
end

return function(information: Types.Information, options: Types.Options): Types.Context
    local character = options.Character
    local root = character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart
    assert(root and root:IsA("BasePart"), "Emotes require a character root")
    local characterRoot: BasePart = root
    local alive = true
    local idleSuspended = false
    local releaseIdle: (() -> ())? = nil
    local owned: { [Types.CleanupTask]: boolean } = {}
    local registeredModels: { [Model]: boolean } = {}
    local heldTracks: { [AnimationTrack]: Animator } = {}
    local preview = options.Preview == true
    local previewSounds: Folder?
    local context: Types.Context

    local function dispose(resource: Types.CleanupTask)
        if typeof(resource) == "RBXScriptConnection" then
            resource:Disconnect()
        elseif typeof(resource) == "thread" then
            if resource ~= coroutine.running() then
                pcall(task.cancel, resource)
            end
        elseif typeof(resource) == "Instance" then
            if resource:IsA("AnimationTrack") then
                resource:Stop(0)
            elseif resource:IsA("Tween") then
                resource:Cancel()
            end
            resource:Destroy()
        else
            resource()
        end
    end

    local function registerModel(model: Model)
        if preview and options.RegisterAnimationModel and not registeredModels[model] then
            registeredModels[model] = true
            options.RegisterAnimationModel(model)
        end
    end

    local function asset(path: string): Instance
        local result = options.Assets
        for segment in path:gmatch("[^./]+") do
            local child = result:FindFirstChild(segment)
            assert(child, `Missing emote asset {options.Assets.Name}/{path}`)
            result = child
        end
        return result
    end

    local function awaitAnimations(tracks: { AnimationTrack }): boolean
        local deadline = os.clock() + 15
        while alive do
            local ready = true
            for _, track in tracks do
                if track.Length <= 0 then
                    ready = false
                    break
                end
            end
            if ready then
                return true
            end
            assert(os.clock() < deadline, "Emote animation failed to load")
            task.wait()
        end
        return false
    end

    context = {
        Character = character,
        Root = characterRoot,
        Assets = options.Assets,
        Role = options.Role or 1,
        Seed = options.Seed or 1,
        IsLocal = options.IsLocal == true,
        UserId = options.UserId or 0,
        ExtraData = options.ExtraData or {},
        Information = information,
        IsAlive = function(_self: Types.Context)
            return alive
        end,
        Asset = function(_self: Types.Context, path: string)
            return asset(path)
        end,
        Animation = function(_self: Types.Context, path: string)
            local value = asset(path)
            assert(value:IsA("Animation"), `{path} must be an Animation`)
            return value
        end,
        Model = function(_self: Types.Context, path: string)
            local value = asset(path)
            assert(value:IsA("Model"), `{path} must be a Model`)
            return value
        end,
        Sound = function(_self: Types.Context, path: string)
            local value = asset(path)
            assert(value:IsA("Sound"), `{path} must be a Sound`)
            return value
        end,
        Add = function(_self: Types.Context, resource: Types.CleanupTask)
            if alive then
                if
                    preview
                    and typeof(resource) == "Instance"
                    and resource:IsA("BillboardGui")
                    and not owned[resource]
                then
                    local size = resource.Size
                    local offset = resource.StudsOffset
                    local worldOffset = resource.StudsOffsetWorldSpace
                    local lastModelScale, lastGuiScale = -1, -1
                    local function scaleBillboard()
                        local modelScale = character:GetScale()
                        local guiScale = if options.GuiScale then options.GuiScale() else 1
                        if modelScale == lastModelScale and guiScale == lastGuiScale then
                            return
                        end
                        lastModelScale, lastGuiScale = modelScale, guiScale
                        resource.Size = UDim2.new(
                            size.X.Scale * modelScale,
                            size.X.Offset * guiScale,
                            size.Y.Scale * modelScale,
                            size.Y.Offset * guiScale
                        )
                        resource.StudsOffset = offset * modelScale
                        resource.StudsOffsetWorldSpace = worldOffset * modelScale
                    end
                    scaleBillboard()
                    local connection = RunService.PreRender:Connect(scaleBillboard)
                    owned[connection] = true
                end
                owned[resource] = true
            else
                dispose(resource)
            end
        end,
        Spawn = function(self: Types.Context, callback: () -> ())
            if not alive then
                return
            end
            local pending: thread
            pending = task.defer(function()
                if alive then
                    callback()
                end
                owned[pending] = nil
            end)
            self:Add(pending)
        end,
        Delay = function(self: Types.Context, seconds: number, callback: () -> ())
            if not alive then
                return
            end
            local pending: thread
            pending = task.delay(seconds, function()
                if alive then
                    callback()
                end
                owned[pending] = nil
            end)
            self:Add(pending)
        end,
        Connect = function(self: Types.Context, signal: RBXScriptSignal, callback: (...any) -> ()): RBXScriptConnection
            local connection = signal:Connect(function(...)
                if alive then
                    callback(...)
                end
            end)
            self:Add(connection)
            return connection
        end,
        OnEnded = function(self: Types.Context, track: AnimationTrack, callback: () -> ())
            local connection: RBXScriptConnection
            connection = track.Ended:Connect(function()
                connection:Disconnect()
                owned[connection] = nil
                if alive then
                    callback()
                end
            end)
            self:Add(connection)
        end,
        PlayAnimation = function(
            self: Types.Context,
            model: Model,
            animation: Animation,
            settings: Types.AnimationOptions?
        ): AnimationTrack
            assert(alive, "Cannot play an animation after cleanup")
            local controller = model:FindFirstChildOfClass("Humanoid")
                or model:FindFirstChildOfClass("AnimationController")
            assert(controller, `Missing animation controller in {model.Name}`)
            local existing = controller:FindFirstChildOfClass("Animator")
            local animator: Animator
            if existing then
                animator = existing
            else
                local created = Instance.new("Animator")
                created.Parent = controller
                animator = created
            end
            local config: Types.AnimationOptions = settings or {}
            if model == character and not idleSuspended and config.Priority ~= Enum.AnimationPriority.Idle then
                idleSuspended = true
                local release = suspendIdleAnimations(animator)
                releaseIdle = release
                self:Add(function()
                    if releaseIdle == release then
                        releaseIdle = nil
                    end
                    release()
                end)
            end
            local track: AnimationTrack
            if preview then
                registerModel(model)
                track = animator:LoadAnimation(animation)
                track.Priority = config.Priority or Enum.AnimationPriority.Action4
                track.Looped = config.Looped == true
            else
                -- Ordinary gameplay playback keeps Utils' non-yielding start, fade and
                -- ownership rules. Only explicitly grouped tracks wait for decoding.
                local loaded = Utils:PlayAnimation(
                    model,
                    animation,
                    config.Priority or Enum.AnimationPriority.Action4,
                    config.Looped == true,
                    nil,
                    config.LoadOnly == true or config.HoldLastFrame == true
                )
                assert(loaded, `Unable to load animation {animation.Name}`)
                track = loaded
            end
            self:Add(track)
            if model == character then
                self:Add(CharacterMirror.TrackAnimation(character, track))
            end
            if config.HoldLastFrame and not config.Looped then
                heldTracks[track] = animator
            end
            if not config.LoadOnly and (preview or config.HoldLastFrame) then
                self:PlayTogether({ track })
            end
            return track
        end,
        PlayTogether = function(self: Types.Context, tracks: { AnimationTrack })
            -- Decode every track before advancing any of them. Shared actor/prop
            -- sequences otherwise drift when one animation is still downloading.
            if not awaitAnimations(tracks) then
                return
            end
            local function play()
                if not alive then
                    return
                end
                for _, track in tracks do
                    local heldAnimator = heldTracks[track]
                    track:Play(0.1, 1, if heldAnimator then 0 else 1)
                    track.TimePosition = 0
                    if heldAnimator then
                        -- A paused track keeps its final pose without briefly stopping
                        -- and restoring the prop's bind pose at the end of the clip.
                        local elapsed = 0
                        local lastFrame = math.max(0, track.Length - 0.0001)
                        local running = RunService:IsRunning()
                        local signal = if running then RunService.PreAnimation else RunService.PreRender
                        local connection: RBXScriptConnection
                        connection = self:Connect(signal, function(deltaTime: number)
                            elapsed =
                                math.min(lastFrame, elapsed + (if running then deltaTime else math.min(deltaTime, 0.1)))
                            track.TimePosition = elapsed
                            if not running then
                                heldAnimator:StepAnimations(0)
                            end
                            if elapsed >= lastFrame then
                                connection:Disconnect()
                                owned[connection] = nil
                            end
                        end)
                    end
                end
            end
            if options.StartAnimations then
                options.StartAnimations(play)
            else
                play()
            end
        end,
        PlaySequence = function(self: Types.Context, phases: { { AnimationTrack } })
            -- Prepare the whole sequence before the intro. Stopped starts the next phase
            -- during the outgoing fade; Ended would wait until the neutral pose.
            local tracks = {}
            for index, phase in phases do
                assert(#phase > 0, "Animation phases cannot be empty")
                if index < #phases then
                    assert(not phase[1].Looped and not heldTracks[phase[1]], "A transition needs a finishing track")
                end
                for _, track in phase do
                    table.insert(tracks, track)
                end
            end
            assert(#phases > 0, "Animation sequences cannot be empty")
            if not awaitAnimations(tracks) then
                return
            end
            for index = 1, #phases - 1 do
                local connection: RBXScriptConnection
                connection = phases[index][1].Stopped:Connect(function()
                    connection:Disconnect()
                    owned[connection] = nil
                    if alive then
                        self:PlayTogether(phases[index + 1])
                    end
                end)
                self:Add(connection)
            end
            self:PlayTogether(phases[1])
        end,
        PlaySound = function(self: Types.Context, source: Sound, looped: boolean?): Sound?
            -- UI Labs remains silent; emote audio is only played in a running game.
            if preview and not RunService:IsRunning() then
                return nil
            end
            local sound: Sound?
            if preview then
                if not previewSounds then
                    local folder = Instance.new("Folder")
                    folder.Name = "EmotePreviewAudio"
                    folder.Parent = SoundService
                    previewSounds = folder
                    self:Add(folder)
                end
                -- UI audio has no distance falloff. Reuse the normal SFX volume binding,
                -- and retain sounds until they finish or this preview is cleaned up.
                sound = Utils:PlayEmoteSound(true, previewSounds, source, true)
                if sound then
                    sound.Looped = looped == true
                    if not sound.Looped then
                        local completed = sound
                        self:Connect(completed.Ended, function()
                            owned[completed] = nil
                            completed:Destroy()
                        end)
                    end
                end
            else
                sound = Utils:PlayEmoteSound(self.IsLocal, characterRoot, source, looped == true)
            end
            if sound then
                self:Add(sound)
            end
            return sound
        end,
        Clone = function<T>(self: Types.Context, source: T & Instance): T
            local clone = source:Clone()
            assert(clone, "Emote asset must be Archivable")
            if preview then
                sanitize(clone)
            end
            self:Add(clone)
            return clone :: T
        end,
        CloneCharacter = function(self: Types.Context, source: Model): Model
            local archivable = source.Archivable
            local clone = Utils:CloneCharacterModel(source, true)
            source.Archivable = archivable
            assert(clone, "Cannot clone emote character")
            -- Keep the portrait independent of props/partners already attached to its
            -- owner.
            for _, child in clone:GetChildren() do
                if child:GetAttribute("EmotePresentation") or child.Name == "PreviewEmote" then
                    child:Destroy()
                end
            end
            clone.PrimaryPart = clone:FindFirstChild("HumanoidRootPart") :: BasePart
            for _, joint in clone:GetDescendants() do
                if
                    joint:IsA("JointInstance")
                    and (
                        (joint.Part0 and not joint.Part0:IsDescendantOf(clone))
                        or (joint.Part1 and not joint.Part1:IsDescendantOf(clone))
                    )
                then
                    joint:Destroy()
                end
            end
            if preview then
                sanitize(clone)
            end
            self:Add(clone)
            return clone
        end,
        Offset = function(_self: Types.Context, offset: CFrame): CFrame
            return offset.Rotation + offset.Position * character:GetScale()
        end,
        Weld = function(self: Types.Context, target: BasePart, part: BasePart, offset: CFrame?): Weld
            local weld = Instance.new("Weld")
            weld.Name = "EmoteAttachment"
            weld.Part0 = target
            weld.Part1 = part
            weld.C0 = if offset then self:Offset(offset) else target.CFrame:ToObjectSpace(part.CFrame)
            part.CFrame = target.CFrame * weld.C0
            weld.Parent = part
            self:Add(weld)
            return weld
        end,
        Attach = function(
            self: Types.Context,
            model: Model,
            target: BasePart,
            offset: CFrame?,
            absoluteScale: boolean?
        ): Model
            model:SetAttribute("EmotePresentation", true)
            model:ScaleTo((if absoluteScale then 1 else model:GetScale()) * character:GetScale())
            local primary = model.PrimaryPart
            assert(primary, `Missing PrimaryPart in {model.Name}`)
            local position = target.CFrame * self:Offset(offset or CFrame.identity)
            model:PivotTo(position * primary.PivotOffset)
            if preview then
                sanitize(model)
            end
            self:Weld(target, primary)
            model.Parent = character
            self:Add(model)
            return model
        end,
        SetCFrame = function(_self: Types.Context, cframe: CFrame)
            local anchor = characterRoot:FindFirstChild("PreviewActorAnchor")
            if preview and anchor and anchor:IsA("Weld") and anchor.Part0 then
                anchor.C0 = (anchor.Part0 :: BasePart).CFrame:ToObjectSpace(cframe)
                characterRoot.CFrame = cframe
            else
                character:PivotTo(cframe * characterRoot.CFrame:Inverse() * character:GetPivot())
            end
        end,
        Face = function(self: Types.Context, target: Model, degrees: number?)
            local otherRoot = target:FindFirstChild("HumanoidRootPart") or target.PrimaryPart
            if not otherRoot or not otherRoot:IsA("BasePart") then
                return
            end
            local delta = otherRoot.Position - characterRoot.Position
            if delta.Magnitude < 0.001 then
                return
            end
            self:SetCFrame(
                CFrame.lookAt(characterRoot.Position, otherRoot.Position) * CFrame.Angles(0, math.rad(degrees or 0), 0)
            )
        end,
        Freeze = function(self: Types.Context)
            local wasAnchored = characterRoot.Anchored
            if not preview then
                characterRoot.Anchored = true
            end
            self:Add(function()
                characterRoot.Anchored = wasAnchored
            end)
        end,
        DisableMovement = function(self: Types.Context)
            if not preview and self.IsLocal then
                local restore = Utils:DisableMovement()
                if restore then
                    self:Add(restore)
                end
            end
        end,
        MoveForward = function(self: Types.Context, speed: number)
            -- Stage previews show locomotion in place; gameplay keeps normal movement.
            if preview or not self.IsLocal then
                return
            end
            local humanoid = character:FindFirstChildOfClass("Humanoid")
            if not humanoid then
                return
            end
            self:Connect(RunService.RenderStepped, function()
                if humanoid.WalkSpeed > 0 then
                    humanoid:Move(characterRoot.CFrame.LookVector * math.min(speed / humanoid.WalkSpeed, 1), false)
                end
            end)
            self:Add(function()
                humanoid:Move(Vector3.zero)
            end)
        end,
        GetParticipant = function(_self: Types.Context, role: number): Model?
            if preview then
                return options.Actors and options.Actors[role]
            end
            local userId = options.Participants and options.Participants[role]
            local player = if userId then Players:GetPlayerByUserId(userId) else nil
            return player and player.Character
        end,
        GetNearbyActors = function(_self: Types.Context)
            local actors: { Types.Actor } = {}
            if preview then
                local actorsList: { Model } = options.Actors or {}
                for index, model in actorsList do
                    table.insert(actors, { Character = model, UserId = index })
                end
            else
                for _, player in Players:GetPlayers() do
                    if player.Character then
                        table.insert(actors, { Character = player.Character, UserId = player.UserId })
                    end
                end
            end
            return actors
        end,
        GetTime = function(_self: Types.Context)
            return workspace:GetServerTimeNow()
        end,
        GuiParent = function(_self: Types.Context)
            if options.GuiRoot then
                return options.GuiRoot
            end
            assert(not preview, "Preview must provide its own GUI parent")
            local player = Players.LocalPlayer
            assert(player, "Emote UI is client-only")
            local screen = Instance.new("ScreenGui")
            screen.Name = "EmotePresentation"
            screen.ResetOnSpawn = false
            screen.IgnoreGuiInset = true
            screen.Parent = player:WaitForChild("PlayerGui")
            context:Add(screen)
            options.GuiRoot = screen
            context:Add(CharacterMirror.TrackGui(character, screen))
            return screen
        end,
        Billboard = function(self: Types.Context, gui: GuiObject, adornee: BasePart, offset: Vector3?)
            local parent = self:GuiParent()
            gui.Parent = parent
            gui.Visible = false
            self:Add(gui)
            if not preview then
                self:Add(CharacterMirror.TrackBillboard(character, gui, adornee, offset))
            end
            if preview then
                -- Preview UI may live inside a scaled, inset frame. World billboards use
                -- screen coordinates and distance scaling, which do not fit that frame.
                local function update()
                    local camera = workspace.CurrentCamera
                    if not camera or not adornee:IsDescendantOf(workspace) then
                        gui.Visible = false
                        return
                    end
                    local position = adornee.Position + (offset or Vector3.zero)
                    -- AbsolutePosition uses screen coordinates even when the ScreenGui
                    -- ignores insets.
                    local point, onScreen = camera:WorldToScreenPoint(position)
                    local origin = if parent:IsA("GuiBase2d") then parent.AbsolutePosition else Vector2.zero
                    local scale = math.max(if options.GuiScale then options.GuiScale() else 1, 0.001)
                    gui.Position = UDim2.fromOffset((point.X - origin.X) / scale, (point.Y - origin.Y) / scale)
                    gui.Visible = onScreen and point.Z > 0
                end
                self:Connect(RunService.RenderStepped, update)
                update()
            else
                local package = ReplicatedStorage.FusionPackage
                local Fusion = require("@packages/Fusion")
                local scope = Fusion.scoped(Fusion)
                self:Add(function()
                    scope:doCleanup()
                end)
                local billboards = require(package.Components.Base.Billboards)(scope)
                billboards[adornee] = {
                    Gui = gui,
                    Visible = scope:Value(false),
                    Offset = offset
                }
            end
        end,
        Emit = function(self: Types.Context, target: Instance)
            for _, instance in { target, table.unpack(target:GetDescendants()) } do
                if instance:IsA("ParticleEmitter") then
                    local delayTime = instance:GetAttribute("EmitDelay")
                    self:Delay(if typeof(delayTime) == "number" then delayTime else 0, function()
                        local count = instance:GetAttribute("EmitCount")
                        local duration = instance:GetAttribute("EmitDuration")
                        if typeof(duration) == "number" and duration > 0 then
                            local enabled = instance.Enabled
                            instance.Enabled = true
                            self:Delay(duration, function()
                                instance.Enabled = enabled
                            end)
                        else
                            local particleCount = if typeof(count) == "number" then count else 1
                            instance:Emit(particleCount)
                            CharacterMirror.Emit(instance, particleCount)
                        end
                    end)
                end
            end
        end,
        HideAvatar = function(self: Types.Context)
            local originals: { [Instance]: number } = {}
            for _, instance in character:GetDescendants() do
                local child = instance
                while child.Parent and child.Parent ~= character do
                    child = child.Parent
                end
                if
                    (child:IsA("BasePart") or child:IsA("Accessory"))
                    and (instance:IsA("BasePart") or instance:IsA("Decal"))
                then
                    originals[instance] = instance.Transparency
                    if instance:IsA("BasePart") then
                        instance.Transparency = 1
                    elseif instance:IsA("Decal") then
                        instance.Transparency = 1
                    end
                end
            end
            self:Add(function()
                for instance, transparency in originals do
                    if instance:IsA("BasePart") then
                        instance.Transparency = transparency
                    elseif instance:IsA("Decal") then
                        instance.Transparency = transparency
                    end
                end
            end)
        end,
        ResumeIdle = function(_self: Types.Context)
            local release = releaseIdle
            if not release then
                return
            end
            releaseIdle = nil
            idleSuspended = false
            release()
        end,
        Destroy = function(_self: Types.Context)
            if not alive then
                return
            end
            alive = false
            -- Stop callbacks first so stopped tracks cannot start another phase during
            -- cleanup.
            for resource in owned do
                if typeof(resource) == "RBXScriptConnection" or typeof(resource) == "thread" then
                    owned[resource] = nil
                    dispose(resource)
                end
            end
            for resource in owned do
                if typeof(resource) == "function" then
                    owned[resource] = nil
                    local ok, message = pcall(dispose, resource)
                    if not ok then
                        warn(message)
                    end
                end
            end
            for resource in owned do
                local ok, message = pcall(dispose, resource)
                if not ok then
                    warn(message)
                end
            end
            table.clear(owned)
        end
    } :: Types.Context
    context:Add(character.Destroying:Connect(function()
        context:Destroy()
    end))
    return context
end
