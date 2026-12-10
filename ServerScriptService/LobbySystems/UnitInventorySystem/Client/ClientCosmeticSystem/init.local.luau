local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetLoader = require(Shared:WaitForChild("AssetLoader"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local UnitCosmeticMounts = require(Shared:WaitForChild("UnitCosmeticMounts"))
local Utils = require(Shared:WaitForChild("Utils"))

local function hasCosmeticMount(cosmeticData): boolean
    local model = cosmeticData and cosmeticData.Model
    return model ~= nil and UnitCosmeticMounts.Get(model.Unit) ~= nil
end

local isOtherCosmeticsEnabled = true
local localPlayer = Players.LocalPlayer
local replica: ReplicaClient.Replica

type ReplicatedUnitData = {
    Unit: string,
    Skin: string,
    Shiny: boolean
}
type ReplicatedCosmeticData = {
    Animation: ReplicatedUnitData,
    VFX: ReplicatedUnitData,
    Model: ReplicatedUnitData
}

local ObjectsToClear = {
    "Humanoid",
    "ParticleEmitter",
    "Beam",
    "Trail",
    "PointLight",
    "SpotLight",
    "Script",
    "LocalScript",
    "ModuleScript"
}

-- PlayAnimation stands ship with a Humanoid; sanitization destroys Humanoids. Swap to
-- AnimationController first so float idles still play when VFX is unequipped.
local function preparePlayAnimationRigs(unitModel: Model)
    for _, instance in { unitModel, table.unpack(unitModel:GetDescendants()) } do
        if not instance:IsA("Model") or not instance:HasTag("PlayAnimation") then
            continue
        end

        local controller = instance:FindFirstChildOfClass("Humanoid")
            or instance:FindFirstChildOfClass("AnimationController")
        local animation = instance:FindFirstChildOfClass("Animation")
        if not controller or not animation then
            continue
        end

        if controller:IsA("Humanoid") then
            local replacement = Instance.new("AnimationController")
            replacement.Name = controller.Name
            local animator = controller:FindFirstChildOfClass("Animator")
            if animator then
                animator.Parent = replacement
            end
            replacement.Parent = instance
            controller:Destroy()
            controller = replacement
        end

        if not controller:FindFirstChildOfClass("Animator") then
            local animator = Instance.new("Animator")
            animator.Parent = controller
        end
    end
end

local function adjustObjectVFX(child: any, descendant: any)
    if (descendant:IsA("BasePart") or descendant:IsA("Decal")) and not child:HasTag("COSMETIC_VFX") then
        descendant.Transparency = 1
    end

    if descendant:IsA("BasePart") then
        descendant.Anchored = false
        descendant.CanCollide = false
        descendant.CanQuery = false
        descendant.CanTouch = false
        descendant.Massless = true
    end

    if descendant:HasTag("IGNORE_MODEL_VFX") then
        descendant:Destroy()
    end

    if descendant:IsA("Humanoid") then
        descendant:Destroy()
    end

    if descendant:IsA("LocalScript") or descendant:IsA("Script") or descendant:IsA("ModuleScript") then
        descendant:Destroy()
    end
end

local function isCosmeticModelPart(child: Instance, descendant: Instance): boolean
    local current = descendant
    while current do
        if current:HasTag("COSMETIC_MODEL") then
            return true
        end
        if current == child then
            break
        end
        current = current.Parent
    end
    return false
end

-- WeldConstraint solves in physics and trails the rider on props like Benimaru's broom. A
-- Weld keeps the authored offset without that lag.
local function hasCosmeticModelTag(unitModel: Model, instance: Instance?): boolean
    local current = instance
    while current and current ~= unitModel do
        if current:HasTag("COSMETIC_MODEL") then
            return true
        end
        current = current.Parent
    end
    return false
end

local function hardenCosmeticPropWelds(unitModel: Model)
    for _, constraint in unitModel:GetDescendants() do
        if not constraint:IsA("WeldConstraint") then
            continue
        end

        local part0 = constraint.Part0
        local part1 = constraint.Part1
        if not part0 or not part1 then
            continue
        end
        if not (hasCosmeticModelTag(unitModel, part0) or hasCosmeticModelTag(unitModel, part1)) then
            continue
        end

        local weld = Instance.new("Weld")
        weld.Name = "CosmeticPropWeld"
        weld.Part0 = part0
        weld.Part1 = part1
        weld.C0 = part0.CFrame:ToObjectSpace(part1.CFrame)
        weld.C1 = CFrame.new()
        weld.Parent = constraint.Parent
        constraint:Destroy()
    end
end

local function adjustObjectModel(child: any, descendant: any, cosmeticData: {})
    if (descendant:IsA("BasePart") or descendant:IsA("Decal")) and not isCosmeticModelPart(child, descendant) then
        descendant.Transparency = 1
    end

    if descendant:IsA("BasePart") then
        descendant.Anchored = false
        descendant.CanCollide = false
        descendant.CanQuery = false
        descendant.CanTouch = false
        descendant.Massless = true
    end

    if
        child:HasTag("COSMETIC_MODEL")
        and (cosmeticData.Model and cosmeticData.Model.Unit) == (cosmeticData.VFX and cosmeticData.VFX.Unit)
    then
        return
    end

    if table.find(ObjectsToClear, descendant.ClassName) then
        descendant:Destroy()
    end
end

local function setupCosmeticVFX(character: Model, unitModel: Model, cosmeticData)
    preparePlayAnimationRigs(unitModel)

    for _, child: BasePart in unitModel:GetChildren() do
        adjustObjectVFX(child, child)

        for _, descendant: any in child:GetDescendants() do
            adjustObjectVFX(child, descendant)

            local isCosmeticModel = child:HasTag("COSMETIC_MODEL")
            local haveDifferentCosmeticVFX = hasCosmeticMount(cosmeticData)
                or (cosmeticData.Model and cosmeticData.Model.Unit) ~= (cosmeticData.VFX and cosmeticData.VFX.Unit)

            if isCosmeticModel and haveDifferentCosmeticVFX then
                descendant:Destroy()
            end
        end
    end

    local function weldRigParts(rig: Model)
        for _, part in rig:GetChildren() do
            if not part:IsA("BasePart") then
                continue
            end
            local partToWeld = character:FindFirstChild(part.Name)
            if not partToWeld or not partToWeld:IsA("BasePart") then
                continue
            end

            local weld = Instance.new("Weld", part)
            weld.Part0 = partToWeld
            weld.Part1 = part
        end
    end

    weldRigParts(unitModel)
    for _, child in unitModel:GetChildren() do
        if child:IsA("Model") and child:HasTag("COSMETIC_VFX_RIG") then
            weldRigParts(child)
        end
    end
end

local function setupCosmeticModel(character: Model, unitModel: Model, cosmeticData)
    preparePlayAnimationRigs(unitModel)

    local animation = cosmeticData.Animation
    local model = cosmeticData.Model
    local hasForeignAnimation = animation
        and model
        and (animation.Unit ~= model.Unit or animation.Skin ~= model.Skin or animation.Shiny ~= model.Shiny)
    if hasForeignAnimation then
        -- Keep tagged props attached to their rig without inheriting another rig's prop
        -- animation.
        for _, joint in unitModel:GetDescendants() do
            if not joint:IsA("Motor6D") or not joint.Part0 or not joint.Part1 then
                continue
            end
            if not isCosmeticModelPart(unitModel, joint.Part1) then
                continue
            end
            local owner = joint.Part1.Parent
            local independentlyAnimated = false
            while owner and owner ~= unitModel do
                if owner:IsA("Model") and owner:HasTag("PlayAnimation") and joint.Part0:IsDescendantOf(owner) then
                    independentlyAnimated = true
                    break
                end
                owner = owner.Parent
            end
            if independentlyAnimated then
                continue
            end

            local weld = Instance.new("Weld")
            weld.Name = joint.Name
            weld.Part0 = joint.Part0
            weld.Part1 = joint.Part1
            weld.C0 = joint.C0
            weld.C1 = joint.C1
            weld.Parent = joint.Parent
            joint:Destroy()
        end
    end

    for _, child: BasePart in unitModel:GetChildren() do
        adjustObjectModel(child, child, cosmeticData)

        for _, descendant: any in child:GetDescendants() do
            adjustObjectModel(child, descendant, cosmeticData)
        end
    end

    for _, part in unitModel:GetChildren() do
        if not part:IsA("BasePart") then
            continue
        end
        local partToWeld = character:FindFirstChild(part.Name)
        if not partToWeld then
            continue
        end

        if part.Parent and part.Parent:HasTag("COSMETIC_IGNORE_WELD") then
            continue
        end
        if part.Parent and part.Parent.Parent and part.Parent.Parent:HasTag("COSMETIC_IGNORE_WELD") then
            continue
        end

        local weld = Instance.new("Weld", part)
        weld.Part0 = partToWeld
        weld.Part1 = part
    end

    hardenCosmeticPropWelds(unitModel)
end

local EquipFunctions = {
    VFX = function(player, character, data: ReplicatedUnitData, cosmeticData: ReplicatedCosmeticData)
        local unitName = data.Unit
        local skinName = data.Skin
        local isShiny = data.Shiny

        local unitModel = AssetLoader:GetAssetModel(unitName, { Shiny = isShiny, Skin = skinName }):Clone()
        unitModel:PivotTo(character:GetPivot())
        setupCosmeticVFX(character, unitModel, cosmeticData)

        do
            local existing = character:FindFirstChild("COSMETIC_VFX")
            if existing then
                existing:Destroy()
            end
        end

        unitModel.Parent = character
        unitModel.Name = "COSMETIC_VFX"
        Utils:TagModel(unitModel, "COSMETIC")
    end,

    Model = function(player, character, data: ReplicatedUnitData, cosmeticData: ReplicatedCosmeticData)
        if UnitCosmeticMounts.Get(data.Unit) then
            -- The server mount lifecycle owns this model and its weld.
            return
        end
        local unitName = data.Unit
        local skinName = data.Skin
        local isShiny = data.Shiny

        local unitModel = AssetLoader:GetAssetModel(unitName, { Shiny = isShiny, Skin = skinName }):Clone()
        unitModel:PivotTo(character:GetPivot())
        setupCosmeticModel(character, unitModel, cosmeticData)

        do
            local existing = character:FindFirstChild("COSMETIC_MODEL")
            if existing then
                existing:Destroy()
            end
        end
        unitModel.Parent = character
        unitModel.Name = "COSMETIC_MODEL"
        Utils:TagModel(unitModel, "COSMETIC")
    end,

    Animation = function(player, character, data: ReplicatedUnitData, cosmeticData: ReplicatedCosmeticData)
        if hasCosmeticMount(cosmeticData) then
            -- Keep the saved Animation slot; the mount owns the current rider pose.
            return
        end
        local unitName = data.Unit
        local skinName = data.Skin
        local isShiny = data.Shiny

        local unitModel = AssetLoader:GetAssetModel(unitName, { Shiny = isShiny, Skin = skinName }):Clone()
        local unitAnimations = unitModel:FindFirstChild("Animations")
        if unitModel:HasTag("IGNORE_ANIMATION_COSMETIC") then
            return
        end

        local function getCosmeticAnimation(animationName: string): Animation?
            local animation = unitAnimations and unitAnimations:FindFirstChild(animationName)
            if animation and animation:HasTag("IGNORE_ANIMATION_COSMETIC") then
                return
            end
            return animation
        end

        local unitIdle = getCosmeticAnimation("CosmeticIdle") or getCosmeticAnimation("Idle")
        local unitWalk = getCosmeticAnimation("CosmeticRun") -- Do not use normal unit walk.
        local unitSprint = getCosmeticAnimation("CosmeticSprint") or getCosmeticAnimation("Sprint") or unitWalk

        player:SetAttribute("SprintAnimation", unitSprint and unitSprint.AnimationId or nil)

        if not unitIdle and not unitWalk then
            return
        end

        local newAnimate = script.Animate:Clone()
        local newAnimateIdle = newAnimate.idle.Animation1
        local newAnimateWalk = newAnimate.walk.WalkAnim
        if unitIdle then
            newAnimateIdle.AnimationId = unitIdle.AnimationId
        end
        if unitWalk then
            newAnimateWalk.AnimationId = unitWalk.AnimationId
        end

        local humanoid = character:FindFirstChildOfClass("Humanoid")
        local animator: Animator = humanoid and humanoid:FindFirstChildOfClass("Animator")

        if animator then
            for _, track in animator:GetPlayingAnimationTracks() do
                if not track:GetAttribute("CosmeticMountAnimation") then
                    track:Stop(0)
                end
            end
        end

        character.Animate:Destroy()
        newAnimate.Parent = character
        newAnimate.Enabled = true
    end
}

-- Model props (broom) must exist before Animation starts. Animate swaps idle/walk tracks
-- while the broom keeps its own loop, so lock phases every frame.
local EquipOrder = { "Model", "VFX", "Animation" }
local PropSyncByPlayer: { [Player]: RBXScriptConnection } = {}

local function stopCosmeticPropSync(player: Player)
    local connection = PropSyncByPlayer[player]
    if not connection then
        return
    end
    connection:Disconnect()
    PropSyncByPlayer[player] = nil
end

local function collectPropAnimators(cosmeticModel: Model): { Animator }
    local animators = {}
    for _, instance in { cosmeticModel, table.unpack(cosmeticModel:GetDescendants()) } do
        if not instance:IsA("Model") or not instance:HasTag("PlayAnimation") then
            continue
        end

        local controller = instance:FindFirstChildOfClass("AnimationController")
            or instance:FindFirstChildOfClass("Humanoid")
        local propAnimator = controller and controller:FindFirstChildOfClass("Animator")
        if propAnimator then
            table.insert(animators, propAnimator)
        end
    end
    return animators
end

local function pickReferenceTrack(animator: Animator): AnimationTrack?
    local idleTrack: AnimationTrack? = nil
    local fallback: AnimationTrack? = nil
    for _, track in animator:GetPlayingAnimationTracks() do
        if track:GetAttribute("CosmeticMountAnimation") or not track.IsPlaying then
            continue
        end
        if track.Priority == Enum.AnimationPriority.Movement then
            return track
        elseif track.Priority == Enum.AnimationPriority.Idle then
            idleTrack = track
        else
            fallback = fallback or track
        end
    end
    return idleTrack or fallback
end

local function startCosmeticPropSync(player: Player, character: Model)
    stopCosmeticPropSync(player)

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
    local cosmeticModel = character:FindFirstChild("COSMETIC_MODEL")
    if not animator or not cosmeticModel then
        return
    end

    local propAnimators = collectPropAnimators(cosmeticModel)
    if #propAnimators == 0 then
        return
    end

    PropSyncByPlayer[player] = RunService.Heartbeat:Connect(function()
        if character.Parent == nil or cosmeticModel.Parent ~= character then
            stopCosmeticPropSync(player)
            return
        end

        local referenceTrack = pickReferenceTrack(animator)
        if not referenceTrack or referenceTrack.Length <= 0 then
            return
        end

        local phase = referenceTrack.TimePosition
        for _, propAnimator in propAnimators do
            for _, track in propAnimator:GetPlayingAnimationTracks() do
                if track.Length > 0 then
                    track.TimePosition = phase % track.Length
                end
            end
        end
    end)
end

local function equipCosmetic(player: Player, cosmeticData: {})
    local character = player.Character or player.CharacterAdded:Wait()

    for _, cosmeticType in EquipOrder do
        local unitInfo = cosmeticData and cosmeticData[cosmeticType]
        if unitInfo then
            EquipFunctions[cosmeticType](player, character, unitInfo, cosmeticData)
        end
    end

    startCosmeticPropSync(player, character)
end

local function unequipCosmetic(player: Player, nextCosmeticData: {}?)
    stopCosmeticPropSync(player)

    local character = player.Character or player.CharacterAdded:Wait()

    for _, part in character:GetDescendants() do
        if part:HasTag("COSMETIC") then
            part:Destroy()
        end
    end

    player:SetAttribute("SprintAnimation", nil)

    local newAnimate = script.Animate:Clone()

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local animator: Animator = humanoid and humanoid:FindFirstChildOfClass("Animator")

    if animator and not hasCosmeticMount(nextCosmeticData) then
        for _, track in animator:GetPlayingAnimationTracks() do
            if not track:GetAttribute("CosmeticMountAnimation") then
                track:Stop(0)
            end
        end
    end

    character.Animate:Destroy()

    newAnimate.Enabled = true
    newAnimate.Parent = character
end

local pendingUpdates = {}

local function updateCosmetic(player: Player, cosmeticData: {})
    if pendingUpdates[player] then
        task.cancel(pendingUpdates[player])
    end

    pendingUpdates[player] = task.delay(0, function() -- 1 frame delay btw, just to be sure
        unequipCosmetic(player, cosmeticData)

        if isOtherCosmeticsEnabled or player == localPlayer then
            equipCosmetic(player, cosmeticData)
        end

        pendingUpdates[player] = nil
    end)
end

local function updateAllCosmetics()
    for playerName, cosmeticData in replica and replica.Data or {} do
        local player = Players:FindFirstChild(playerName)
        if not player then
            continue
        end

        task.spawn(updateCosmetic, player, cosmeticData)
    end
end

local function unequipAllCosmetics()
    for _, player in Players:GetPlayers() do
        if player == localPlayer then
            continue
        end
        unequipCosmetic(player)
    end
end

ReplicaClient.OnNew("CosmeticData", function(newReplica: ReplicaClient.Replica)
    replica = newReplica
    updateAllCosmetics()

    replica.OnClientEvent:Connect(function(player: Player)
        updateCosmetic(player, replica.Data[player.Name])
    end)

    replica:OnChange(function(_, path: { any }, value)
        local playerName = path[1]
        local cosmeticData = replica.Data[playerName]
        local player = Players:FindFirstChild(playerName)
        if not player then
            return
        end

        if cosmeticData then
            updateCosmetic(player, cosmeticData)
        else
            unequipCosmetic(player)
        end
    end)

    replica.Maid:Add(unequipAllCosmetics)
end)

Nodes.BIND_SETTING:InvokeSelf("OtherCosmeticEnabled", function(isEnabled: boolean)
    isOtherCosmeticsEnabled = isEnabled
    updateAllCosmetics()
end)

-- NODE Connections
Nodes.COSMETIC_UPDATE_CLIENT:Connect(updateCosmetic)

Players.PlayerRemoving:Connect(stopCosmeticPropSync)
