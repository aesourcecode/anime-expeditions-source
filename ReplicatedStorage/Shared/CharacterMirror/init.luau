local RunService = game:GetService("RunService")
local Pose = require(script.Pose)

local CharacterMirror = {}
local mirrors = {}
local animatorOwners = {}
local presentations = setmetatable({}, { __mode = "k" })
local RENDER_STEP_NAME = "PartyCharacterMirror/" .. script:GetFullName()
local renderBound = false
local animationConnection: RBXScriptConnection?
local movingParts = {}
local movingCFrames = {}

local ignoredProperties = {
    Parent = true,
    Archivable = true,
    CFrame = true,
    Position = true,
    Orientation = true,
    Rotation = true,
    WorldCFrame = true,
    WorldPosition = true,
    WorldOrientation = true,
    Transform = true,
    LocalTransparencyModifier = true,
    Anchored = true,
    CanCollide = true,
    CanTouch = true,
    CanQuery = true,
    Massless = true,
    AssemblyLinearVelocity = true,
    AssemblyAngularVelocity = true,
    AssemblyCenterOfMass = true,
    AssemblyMass = true,
    AssemblyRootPart = true
}

local function isMount(instance: Instance): boolean
    return instance:IsA("Model") and (instance:HasTag("Mount") or string.sub(instance.Name, 1, 6) == "Mount_")
end

local function isVisual(instance: Instance): boolean
    return instance.ClassName == "Model"
        or instance:IsA("WorldModel")
        or instance.ClassName == "Folder"
        or instance:IsA("Accessory")
        or instance:IsA("BasePart")
        or instance:IsA("JointInstance")
        or instance:IsA("WeldConstraint")
        or instance:IsA("Attachment")
        or instance:IsA("DataModelMesh")
        or instance:IsA("Decal")
        or instance:IsA("SurfaceAppearance")
        or instance:IsA("Clothing")
        or instance:IsA("ShirtGraphic")
        or instance:IsA("BodyColors")
        or instance:IsA("CharacterMesh")
        or instance:IsA("BaseWrap")
        or instance:IsA("Humanoid")
        or instance:IsA("ParticleEmitter")
        or instance:IsA("Beam")
        or instance:IsA("Trail")
        or instance:IsA("Light")
        or instance:IsA("Fire")
        or instance:IsA("Smoke")
        or instance:IsA("Sparkles")
        or instance:IsA("LayerCollector")
        or instance:IsA("GuiObject")
        or instance:IsA("UIComponent")
        or instance:IsA("Camera")
end

local function getPresentation(character: Model)
    local presentation = presentations[character]
    if not presentation then
        presentation = { Roots = {}, Billboards = {}, Tracks = {} }
        presentations[character] = presentation
    end
    return presentation
end

local function retainAnimator(animator: Animator)
    local owner = animatorOwners[animator]
    if not owner then
        owner = { Count = 0, PreferLodEnabled = animator.PreferLodEnabled }
        animatorOwners[animator] = owner
        -- The real actor may be behind the party camera or far from the scene.
        animator.PreferLodEnabled = false
    end
    owner.Count += 1
end

local function releaseAnimator(animator: Animator)
    local owner = animatorOwners[animator]
    owner.Count -= 1
    if owner.Count == 0 then
        animatorOwners[animator] = nil
        if animator.Parent and not animator.PreferLodEnabled then
            animator.PreferLodEnabled = owner.PreferLodEnabled
        end
    end
end

local function updateAnimations(deltaTime: number)
    for mirror in mirrors do
        if mirror.Model:IsDescendantOf(workspace) and mirror.Root.Parent then
            mirror.Pose:UpdateAnimations(deltaTime)
        end
    end
end

local function render(deltaTime: number?)
    if not RunService:IsRunning() then
        updateAnimations(deltaTime or 0)
    end
    table.clear(movingParts)
    table.clear(movingCFrames)

    for mirror in mirrors do
        if not mirror.Model:IsDescendantOf(workspace) or not mirror.Root.Parent then
            continue
        end

        local offset = mirror.CFrame * mirror.Root.CFrame:Inverse()
        mirror.Pose:Resolve(mirror.CFrame)
        for source, record in mirror.Parts do
            local cframe = if record.World then source.CFrame else mirror.Pose.CFrames[source] or offset * source.CFrame
            if record.LastCFrame ~= cframe then
                record.LastCFrame = cframe
                if record.World then
                    record.Clone.CFrame = cframe
                else
                    table.insert(movingParts, record.Clone)
                    table.insert(movingCFrames, cframe)
                end
            end
        end

        for source, clone in mirror.Bones do
            if not mirror.Pose:OwnsBone(source) and clone.Transform ~= source.Transform then
                clone.Transform = source.Transform
            end
        end
    end

    if #movingParts > 0 then
        workspace:BulkMoveTo(movingParts, movingCFrames, Enum.BulkMoveMode.FireCFrameChanged)
    end
end

function CharacterMirror.new(character: Model, root: BasePart, options)
    local model = Instance.new("Model")
    model.Name = "PartyCharacter"
    model.Archivable = false

    local mirror = {
        Model = model,
        Character = character,
        Root = root,
        CFrame = options.CFrame,
        Parts = {},
        Bones = {}
    }
    local records = {}
    local roots = {}
    local references = {}
    local billboardCleanups = {}
    local animators = {}
    local alive = true
    local refreshTask: thread? = nil
    local cosmeticsEnabled = options.CosmeticsEnabled ~= false
    local presentation = getPresentation(character)

    -- Instance references are resolved after a whole inserted subtree is available.
    local function refreshReferences()
        refreshTask = nil
        for source, properties in references do
            local record = records[source]
            for property in properties do
                local target = source[property]
                local targetRecord = target and records[target]
                record.Clone[property] = targetRecord and targetRecord.Clone or nil
            end
        end

        for gui, billboard in presentation.Billboards do
            local guiRecord = records[gui]
            local adorneeRecord = records[billboard.Adornee]
            if guiRecord and adorneeRecord and not billboardCleanups[gui] and options.CreateBillboard then
                billboardCleanups[gui] = options.CreateBillboard(guiRecord.Clone, adorneeRecord.Clone, billboard.Offset)
            end
        end
        if mirror.Pose then
            mirror.Pose:Rebuild(records)
        end
    end

    local function queueReferences()
        if not refreshTask then
            refreshTask = task.defer(refreshReferences)
        end
    end

    local function isCosmetic(instance: Instance): boolean
        return instance.Name == "COSMETIC_MODEL" or instance.Name == "COSMETIC_VFX" or instance:HasTag("COSMETIC")
    end

    local function syncProperty(source: Instance, record, property: string)
        local clone = record.Clone
        if property == "Parent" or property == "Archivable" then
            return
        end
        if source:IsA("BasePart") and ignoredProperties[property] then
            return
        end
        if (source:IsA("Bone") or source:IsA("Motor6D")) and property == "Transform" then
            return
        end
        if (source:IsA("JointInstance") or source:IsA("WeldConstraint")) and property == "Enabled" then
            queueReferences()
        end
        -- Parts stay fully visible in the party scene, but classic face Decals must keep
        -- the source LTM so Dynamic Heads don't stack a second face.
        if property == "LocalTransparencyModifier" then
            if not (source:IsA("Decal") and source.Name == "face") then
                return
            end
        end
        if
            presentation.Billboards[source]
            and (property == "Position" or property == "Visible" or property == "ZIndex")
        then
            return
        end
        if source:IsA("UIScale") and presentation.Billboards[source.Parent] and property == "Scale" then
            return
        end

        -- Changed includes read-only derived properties; only writable visual state is
        -- copied.
        pcall(function()
            local value = source[property]
            if typeof(value) == "Instance" or (references[source] and references[source][property]) then
                references[source] = references[source] or {}
                references[source][property] = true
                queueReferences()
            else
                clone[property] = value
            end
        end)
    end

    local function hasBakedFaceTexture(head: Instance): boolean
        local mesh = head:FindFirstChildOfClass("SpecialMesh")
        if mesh and mesh.TextureId ~= "" then
            return true
        end
        return head:IsA("MeshPart") and head.TextureID ~= ""
    end

    local function add(source: Instance, parent: Instance, inWorld: boolean?)
        -- Exclude the whole mount subtree, including its particles and riding visuals.
        if isMount(source) then
            return
        end
        -- Migrated heads bake the face into the mesh TextureId; cloning the classic
        -- "face" Decal stacks a second face and draws a line on the party mirror.
        if source:IsA("Decal") and source.Name == "face" and source.Parent and hasBakedFaceTexture(source.Parent) then
            return
        end
        if records[source] or not isVisual(source) or (not cosmeticsEnabled and isCosmetic(source)) then
            return
        end

        -- Shallow copies keep scripts, sounds and animators out of the scene. Anchored
        -- parts still need their joints for shared skinned-mesh bone bindings.
        local clone = Instance.fromExisting(source)
        clone.Archivable = false
        for _, tag in clone:GetTags() do
            clone:RemoveTag(tag)
        end

        local record = { Clone = clone, World = inWorld == true }
        records[source] = record
        if source:IsA("BasePart") then
            clone.Anchored = true
            clone.CanCollide = false
            clone.CanTouch = false
            clone.CanQuery = false
            clone.Massless = true
            clone.LocalTransparencyModifier = 0
            clone.CFrame = if inWorld then source.CFrame else mirror.CFrame * root.CFrame:ToObjectSpace(source.CFrame)
            mirror.Parts[source] = record
        elseif source:IsA("Humanoid") then
            clone.EvaluateStateMachine = false
            clone.AutoRotate = false
            clone.AutomaticScalingEnabled = false
            clone.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
        elseif source:IsA("Bone") then
            mirror.Bones[source] = clone
            local part = source:FindFirstAncestorWhichIsA("BasePart")
            if part and part.Parent == character then
                clone.Transform = CFrame.identity
            end
        elseif source:IsA("Motor6D") then
            clone.Transform = CFrame.identity
        elseif source:IsA("ParticleEmitter") then
            clone.LocalTransparencyModifier = 0
        elseif source:IsA("Decal") then
            -- Dynamic Heads hide the classic "face" Decal via LocalTransparencyModifier.
            -- Forcing it visible here stacks a second face on the party mirror.
            if source.Name ~= "face" then
                clone.LocalTransparencyModifier = 0
            end
        end

        local referenceProperties
        if source:IsA("JointInstance") or source:IsA("WeldConstraint") then
            referenceProperties = { Part0 = true, Part1 = true }
        elseif source:IsA("Model") then
            referenceProperties = { PrimaryPart = true }
        elseif source:IsA("Beam") or source:IsA("Trail") then
            referenceProperties = { Attachment0 = true, Attachment1 = true }
        elseif source:IsA("BillboardGui") or source:IsA("SurfaceGui") then
            referenceProperties = { Adornee = true }
        elseif source:IsA("ViewportFrame") then
            referenceProperties = { CurrentCamera = true }
        end
        if referenceProperties then
            references[source] = referenceProperties
            for property in referenceProperties do
                clone[property] = nil
            end
        end

        clone.Parent = parent
        if source:IsA("BasePart") then
            -- Humanoid assembly can change a torso's collision when it is parented.
            clone.CanCollide = false
        end
        if not source:IsA("Humanoid") then
            record.Connection = source.Changed:Connect(function(property)
                syncProperty(source, record, property)
            end)
        end
        for _, child in source:GetChildren() do
            add(child, clone, inWorld or source:IsA("WorldModel"))
        end
        queueReferences()
    end

    local function remove(source: Instance)
        if animators[source] then
            animators[source] = nil
            releaseAnimator(source)
        end
        local record = records[source]
        if not record then
            return
        end
        for _, child in source:GetChildren() do
            remove(child)
        end
        if billboardCleanups[source] then
            billboardCleanups[source]()
            billboardCleanups[source] = nil
        end
        if record.Connection then
            record.Connection:Disconnect()
        end
        references[source] = nil
        mirror.Parts[source] = nil
        mirror.Bones[source] = nil
        records[source] = nil
        record.Clone:Destroy()
        queueReferences()
    end

    local function trackAnimator(animator: Animator, source: Instance)
        if animators[animator] then
            return
        end
        local parent = animator.Parent
        while parent and parent ~= source do
            if isMount(parent) then
                return
            end
            parent = parent.Parent
        end
        animators[animator] = true
        retainAnimator(animator)
    end

    function mirror:WatchRoot(source: Instance, parent: Instance)
        if roots[source] then
            return
        end
        records[source] = { Clone = parent }
        local connections = {}
        roots[source] = connections
        table.insert(
            connections,
            source.DescendantAdded:Connect(function(descendant)
                if descendant:IsA("Animator") then
                    trackAnimator(descendant, source)
                end
                local parentRecord = records[descendant.Parent]
                if parentRecord then
                    add(descendant, parentRecord.Clone, parentRecord.World or descendant.Parent:IsA("WorldModel"))
                end
            end)
        )
        table.insert(connections, source.DescendantRemoving:Connect(remove))
        for _, descendant in source:GetDescendants() do
            if descendant:IsA("Animator") then
                trackAnimator(descendant, source)
            end
        end
        for _, child in source:GetChildren() do
            add(child, parent)
        end
    end

    function mirror:UnwatchRoot(source: Instance)
        local connections = roots[source]
        if not connections then
            return
        end
        for _, connection in connections do
            connection:Disconnect()
        end
        for _, child in source:GetChildren() do
            remove(child)
        end
        for animator in animators do
            if animator:IsDescendantOf(source) then
                animators[animator] = nil
                releaseAnimator(animator)
            end
        end
        roots[source] = nil
        records[source] = nil
    end

    function mirror:SetCosmeticsEnabled(enabled: boolean)
        if cosmeticsEnabled == enabled then
            return
        end
        cosmeticsEnabled = enabled
        if self.Pose then
            self.Pose:SetCosmeticsEnabled(enabled)
        end
        for _, child in character:GetChildren() do
            if isCosmetic(child) then
                if enabled then
                    add(child, model)
                else
                    remove(child)
                end
            end
        end
    end

    function mirror:RefreshBillboards()
        queueReferences()
    end

    function mirror:Emit(source: ParticleEmitter, count: number)
        local record = records[source]
        if record then
            record.Clone:Emit(count)
        end
    end

    function mirror:Destroy()
        if not alive then
            return
        end
        alive = false
        mirrors[self] = nil
        if self.Pose then
            self.Pose:Destroy()
        end
        for source in roots do
            self:UnwatchRoot(source)
        end
        if refreshTask then
            task.cancel(refreshTask)
            refreshTask = nil
        end
        model:Destroy()
        if not next(mirrors) and renderBound then
            RunService:UnbindFromRenderStep(RENDER_STEP_NAME)
            if animationConnection then
                animationConnection:Disconnect()
                animationConnection = nil
            end
            renderBound = false
            table.clear(movingParts)
            table.clear(movingCFrames)
        end
    end

    local success, message = xpcall(function()
        mirror:WatchRoot(character, model)
        for guiRoot in presentation.Roots do
            mirror:WatchRoot(guiRoot, options.GuiParent)
        end
        mirror.GuiParent = options.GuiParent
        model.PrimaryPart = records[root] and records[root].Clone
        model.Parent = options.Parent or workspace
        -- Resolve joints before loading the independent idle/emote animator.
        if refreshTask then
            task.cancel(refreshTask)
        end
        refreshReferences()
        mirror.Pose = Pose.new(character, model, root, presentation, options.IdleAnimation, cosmeticsEnabled)
        mirror.Pose:Rebuild(records)
        for _, record in mirror.Parts do
            record.Clone.CanCollide = false
        end
        mirrors[mirror] = true
        if not renderBound then
            animationConnection = RunService.PreAnimation:Connect(updateAnimations)
            -- Move the scene before the shared billboard manager projects its heads and
            -- props.
            RunService:BindToRenderStep(RENDER_STEP_NAME, Enum.RenderPriority.Last.Value + 5, render)
            renderBound = true
        end
    end, debug.traceback)
    if not success then
        mirror:Destroy()
        error(message, 2)
    end
    return mirror
end

-- Emote UI and one-shot particles live outside ordinary character properties. These hooks
-- forward presentation only; gameplay and audio run once on the real actor.
function CharacterMirror.TrackAnimation(character: Model, track: AnimationTrack)
    local presentation = getPresentation(character)
    presentation.Tracks[track] = (presentation.Tracks[track] or 0) + 1
    local active = true
    return function()
        if not active then
            return
        end
        active = false
        local remaining = presentation.Tracks[track] - 1
        presentation.Tracks[track] = if remaining > 0 then remaining else nil
    end
end

function CharacterMirror.TrackGui(character: Model, guiRoot: Instance)
    local presentation = getPresentation(character)
    presentation.Roots[guiRoot] = true
    for mirror in mirrors do
        if mirror.Character == character then
            mirror:WatchRoot(guiRoot, mirror.GuiParent)
        end
    end
    return function()
        presentation.Roots[guiRoot] = nil
        for mirror in mirrors do
            if mirror.Character == character then
                mirror:UnwatchRoot(guiRoot)
            end
        end
    end
end

function CharacterMirror.TrackBillboard(character: Model, gui: GuiObject, adornee: BasePart, offset: Vector3?)
    local presentation = getPresentation(character)
    presentation.Billboards[gui] = { Adornee = adornee, Offset = offset }
    for mirror in mirrors do
        if mirror.Character == character then
            mirror:RefreshBillboards()
        end
    end
    return function()
        presentation.Billboards[gui] = nil
    end
end

function CharacterMirror.Emit(source: ParticleEmitter, count: number)
    for mirror in mirrors do
        mirror:Emit(source, count)
    end
end

return CharacterMirror
