local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local Runtime = require(ReplicatedStorage.Shared.EmoteRuntime)
local stepEditModeAnimations = require(Package.Utils.EditModeAnimations)

local EmotePreview = {}

function EmotePreview.Supports(item): boolean
    return item ~= nil and type(item.Asset) == "string"
end

local function rootOf(model: Model): BasePart
    return model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
end

local function partnerOf(character: Model): Model
    local clone = character:Clone()
    clone.Name = "PreviewPartner"
    for _, child in clone:GetChildren() do
        if not child:IsA("BasePart") and not child:IsA("Humanoid") then
            child:Destroy()
        end
    end
    for _, instance in clone:GetDescendants() do
        for _, tag in instance:GetTags() do
            instance:RemoveTag(tag)
        end
        if instance:IsA("BasePart") then
            instance.Color = Color3.fromRGB(194, 222, 235)
            instance.Material = Enum.Material.SmoothPlastic
            instance.Transparency = if instance.Name == "HumanoidRootPart" then 1 else 0.6
            instance.CanCollide = false
            instance.CanQuery = false
            instance.CanTouch = false
            instance.Anchored = false
            if instance:IsA("MeshPart") then
                instance.TextureID = ""
            end
        elseif instance:IsA("DataModelMesh") then
            instance.TextureId = ""
        elseif
            instance:IsA("Decal")
            or instance:IsA("SurfaceAppearance")
            or instance:IsA("ParticleEmitter")
            or instance:IsA("Trail")
            or instance:IsA("Beam")
            or instance:IsA("LuaSourceContainer")
        then
            instance:Destroy()
        end
    end
    return clone
end

local function anchorActor(pivot: BasePart, actor: Model, offset: CFrame)
    local root = rootOf(actor)
    root.Anchored = false
    actor:PivotTo(pivot.CFrame * offset * root.PivotOffset)
    local weld = Instance.new("Weld")
    weld.Name = "PreviewActorAnchor"
    weld.Part0 = pivot
    weld.Part1 = root
    weld.C0 = offset
    weld.Parent = root
end

function EmotePreview.Detach(character: Model)
    local pivot = character:FindFirstChild("EmotePresentationPivot")
    local root = rootOf(character)
    local anchor = root and root:FindFirstChild("PreviewActorAnchor")
    local stage = pivot and pivot.CFrame
    if anchor then
        anchor:Destroy()
    end
    if root then
        root.Anchored = true
        character.PrimaryPart = root
        if stage then
            character:PivotTo(stage * root.PivotOffset)
        end
    end
    for _, name in { "PreviewEmote", "EmotePresentationPivot" } do
        local child = character:FindFirstChild(name)
        if child then
            child:Destroy()
        end
    end
    character:SetAttribute("PreviewYaw", nil)
    character:SetAttribute("EmotePreviewLoading", nil)
    character:SetAttribute("EmotePreviewError", nil)
end

function EmotePreview.Attach(character: Model, assets: Instance, item)
    local definition = Runtime.GetDefinition(item.Asset, assets)
    if not definition then
        return
    end
    local count = if definition.Information.GhostCompanions
        then 1
        else definition.Information.MultiplePlayersRequired or 1
    assert(count >= 1 and count <= 8, "Emote previews support 1–8 participants")
    local partners = {}
    for role = 2, count do
        partners[role] = partnerOf(character)
    end
    local root = rootOf(character)
    local pivot = Instance.new("Part")
    pivot.Name = "EmotePresentationPivot"
    pivot:SetAttribute("EmotePresentation", true)
    pivot.Transparency = 1
    pivot.Size = Vector3.one * 0.1
    pivot.Anchored = true
    pivot.CanCollide = false
    pivot.CanQuery = false
    pivot.CanTouch = false
    pivot.CFrame = root.CFrame
    pivot.Parent = character
    anchorActor(pivot, character, CFrame.identity)
    character.PrimaryPart = pivot
    character:SetAttribute("PreviewYaw", if count > 1 then -55 else 0)
    local holder = Instance.new("Folder")
    holder.Name = "PreviewEmote"
    holder:SetAttribute("Asset", item.Asset)
    holder.Parent = character
    local reference = Instance.new("ObjectValue")
    reference.Name = "Assets"
    reference.Value = assets
    reference.Parent = holder
    for role, partner in partners do
        partner:SetAttribute("PreviewRole", role)
        partner.Parent = holder
        local offset = CFrame.new((role - 2) * 3.5 * character:GetScale(), 0, -4.2 * character:GetScale())
            * CFrame.Angles(0, math.pi, 0)
        anchorActor(pivot, partner, offset)
    end
end

function EmotePreview.Animate(scope, model: Model, replay, guiParent: Instance, onFramed, extraData, guiScale)
    local holder = model:FindFirstChild("PreviewEmote")
    if not holder then
        return
    end
    local assets = holder.Assets.Value
    local definition = Runtime.GetDefinition(holder:GetAttribute("Asset"), assets)
    if not definition then
        return
    end
    local actors = { model }
    for _, child in holder:GetChildren() do
        if child:IsA("Model") then
            actors[child:GetAttribute("PreviewRole")] = child
        end
    end
    local anchors = {}
    for _, actor in actors do
        local joint = rootOf(actor):FindFirstChild("PreviewActorAnchor")
        anchors[joint] = { C0 = joint.C0, Scale = model:GetScale() }
    end
    local session
    local pending
    local framed = false
    local function stop()
        if pending and pending ~= coroutine.running() then
            pcall(task.cancel, pending)
        end
        pending = nil
        if session then
            session:doCleanup()
            session = nil
        end
    end
    local restart
    restart = function()
        stop()
        pending = task.defer(function()
            if not model:IsDescendantOf(workspace) then
                pending = nil
                return
            end
            session = Fusion.scoped(Fusion)
            local current = session
            model:SetAttribute("EmotePreviewError", nil)
            model:SetAttribute("EmotePreviewLoading", true)
            local animations = {}
            for _, asset in assets:GetDescendants() do
                if asset:IsA("Animation") then
                    table.insert(animations, asset)
                end
            end
            -- Only the selected emote is warmed. Its nested prop animations are included
            -- before any actor starts or the camera measures the scene.
            local loaded, loadError = pcall(ContentProvider.PreloadAsync, ContentProvider, animations)
            pending = nil
            if session ~= current then
                return
            end
            if not loaded then
                model:SetAttribute("EmotePreviewError", tostring(loadError))
                model:SetAttribute("EmotePreviewLoading", false)
                return
            end
            for joint, original in anchors do
                joint.C0 = original.C0.Rotation + original.C0.Position * (model:GetScale() / original.Scale)
                joint.Part1.CFrame = joint.Part0.CFrame * joint.C0
            end
            local registered = {}
            local function register(animated: Model)
                if registered[animated] then
                    return
                end
                registered[animated] = true
                stepEditModeAnimations(current, animated)
            end
            register(model)
            local startGate = Instance.new("BindableEvent")
            table.insert(current, startGate)
            local batches = {}
            local waitingActors = 0
            local started = false
            local readyActors = 0
            local readyRoles = {}
            local actorReady
            local function startAnimations(role, play)
                if started then
                    play()
                    return
                end
                batches[role] = play
                waitingActors += 1
                if waitingActors == #actors then
                    -- The actor, props and all partner roles share this start frame.
                    for _, batch in batches do
                        batch()
                    end
                    started = true
                    startGate:Fire()
                    -- A definition can keep running an effects loop. Its first
                    -- synchronized animation is enough to make the preview ready.
                    table.insert(
                        current,
                        task.defer(function()
                            if session == current then
                                for actorRole in actors do
                                    actorReady(actorRole)
                                end
                            end
                        end)
                    )
                else
                    startGate.Event:Wait()
                end
            end
            actorReady = function(role)
                if readyRoles[role] then
                    return
                end
                readyRoles[role] = true
                if not batches[role] then
                    startAnimations(role, function() end)
                end
                readyActors += 1
                if readyActors ~= #actors then
                    return
                end
                model:SetAttribute("EmotePreviewLoading", false)
                if not framed and onFramed then
                    table.insert(
                        current,
                        task.delay(0.05, function()
                            if session == current then
                                framed = true
                                onFramed(model)
                            end
                        end)
                    )
                end
                local duration = definition.Information.Duration
                if duration then
                    -- Match the UI Labs animation clock when Studio is rendering slowly;
                    -- wall-clock timers would cut the performance short.
                    local elapsed = 0
                    local connection
                    connection = RunService.PreRender:Connect(function(deltaTime)
                        elapsed += if RunService:IsRunning() then deltaTime else math.min(deltaTime, 0.1)
                        if elapsed >= duration + 0.8 then
                            connection:Disconnect()
                            pending = task.defer(restart)
                        end
                    end)
                    table.insert(current, connection)
                end
            end
            for role, actor in actors do
                local context = Runtime.Play(definition, {
                    Character = actor,
                    Assets = assets,
                    Preview = true,
                    Role = role,
                    IsLocal = true,
                    UserId = role,
                    Actors = actors,
                    Seed = 7,
                    GuiRoot = guiParent,
                    GuiScale = guiScale,
                    ExtraData = extraData,
                    RegisterAnimationModel = register,
                    StartAnimations = function(play)
                        startAnimations(role, play)
                    end,
                    OnReady = function()
                        actorReady(role)
                    end,
                    OnError = function(message)
                        model:SetAttribute("EmotePreviewError", message)
                        model:SetAttribute("EmotePreviewLoading", false)
                    end
                })
                table.insert(current, function()
                    context:Destroy()
                end)
            end
        end)
    end
    if replay then
        table.insert(scope, scope:Observer(replay):onChange(restart))
    end
    table.insert(scope, stop)
    restart()
end

return EmotePreview
