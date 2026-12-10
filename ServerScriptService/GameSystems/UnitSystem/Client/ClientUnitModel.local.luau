local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = ReplicatedStorage:WaitForChild("Assets")
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local TableUtils = require(Shared:WaitForChild("Utils"):WaitForChild("Table"))
local VisualEffects = Assets:WaitForChild("VisualEffects")
local UnitPlacementVFX = VisualEffects:WaitForChild("UnitEffects")
local Colors = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Colors"))

local AssetLoader = require(Shared:WaitForChild("AssetLoader"))
local UnitUtils = require(Shared:WaitForChild("UnitUtils"))
local Utils = require(Shared:WaitForChild("Utils"))
local unitReplicas = require(Shared:WaitForChild("UnitReplicas"))

const WELDED_PARTS = { "Torso", "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg", "HumanoidRootPart" }
const SHELL_NAME = "_TransformationShell"

local _DISABLED_CFRAME = CFrame.new(1e9, 1e9, 1e9)
local _MAX_UPGRADE_HIGHLIGHT_COLOR = Color3.new(0.443137, 0.345098, 1)
local OTHER_UNIT_HIGHLIGHT_COLOR = Color3.new(0.419608, 1, 0.466667)
local SCALE_TWEEN = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local SCALE_APPLY_STEP = 0.015
local localPlayer = Players.LocalPlayer

local UpgradeVFXAsset = UnitPlacementVFX:WaitForChild("Upgrade")
local UPGRADE_VFX_WINDOW = 0.25
local UPGRADE_VFX_BUDGET = 8
local upgradeVFXWindowStart = 0
local upgradeVFXWindowCount = 0

local PLACEMENT_SOUND_COOLDOWN = 0.05
local lastPlacementSoundTime = 0

local function tryCastUpgradeVFX(cframe: CFrame)
    local now = os.clock()
    if now - upgradeVFXWindowStart > UPGRADE_VFX_WINDOW then
        upgradeVFXWindowStart = now
        upgradeVFXWindowCount = 0
    end
    if upgradeVFXWindowCount >= UPGRADE_VFX_BUDGET then
        return
    end

    upgradeVFXWindowCount += 1
    Utils:CastVFX(UpgradeVFXAsset, cframe)
end

local function changeHighlightColor(unitModel: Model, color: Color3)
    task.spawn(function()
        local highlight = unitModel:WaitForChild("PlacementHighlight", 10)
        if not highlight then
            return
        end

        for _, obj: ImageLabel in highlight:GetDescendants() do
            if not obj:IsA("ImageLabel") then
                continue
            end
            obj.ImageColor3 = color
        end
    end)
end

local function makePhantom(visualmodel: Model, replicaData: {})
    for _, part: BasePart in visualmodel:GetDescendants() do
        if part:IsA("BasePart") then
            part.Color = replicaData.Owner == localPlayer and Color3.new(0.309804, 1, 0.768627)
                or OTHER_UNIT_HIGHLIGHT_COLOR
            part.Material = Enum.Material.ForceField

            if part.Transparency == 0 then
                part.Transparency = 0.2
            end
        end

        if part:IsA("MeshPart") and part.TextureID then
            part.TextureID = ""
        end

        if part.Name == "FakeHead" then
            part:Destroy()
        end

        if part:IsA("Decal") then
            part.Transparency = 1
        end

        if part:IsA("ParticleEmitter") or part:IsA("Beam") or part:IsA("Trail") then
            part:Destroy()
        end
    end
end

local function playUnitAnimation(
    visualModel: Model,
    animationName: string,
    fallbackAnimation: Animation,
    priority: Enum.AnimationPriority,
    looped: boolean
)
    local unitAnimationRigs = {}
    for _, descendant in visualModel:GetDescendants() do
        if descendant:IsA("Model") and descendant:HasTag("UnitAnimationRig") then
            table.insert(unitAnimationRigs, descendant)
        end
    end

    if #unitAnimationRigs <= 0 then
        local animDir = visualModel:FindFirstChild("Animations", true)
        local animation = animDir and animDir:FindFirstChild(animationName) or fallbackAnimation
        return Utils:PlayAnimation(visualModel, animation, priority, looped)
    end

    local animationTracks = {}
    for _, rig: Model in unitAnimationRigs do
        local animDir = rig:FindFirstChild("Animations", true)
        local animation = animDir and animDir:FindFirstChild(animationName) or fallbackAnimation
        local animationTrack = Utils:PlayAnimation(rig, animation, priority, looped)
        if animationTrack then
            table.insert(animationTracks, animationTrack)
        end
    end
    return animationTracks
end

local function stopUnitAnimation(animationTracks)
    if not animationTracks then
        return
    end

    if typeof(animationTracks) ~= "table" then
        animationTracks = { animationTracks }
    end

    for _, animationTrack: AnimationTrack in animationTracks do
        if animationTrack then
            animationTrack:Stop()
            animationTrack:Destroy()
        end
    end
end

local function playIdle(visualModel: Model, replica: ReplicaClient.Replica)
    local replicaData = replica.Data
    local animationName = replicaData.IdleAnimationName or "Idle"

    return playUnitAnimation(
        visualModel,
        animationName,
        Assets.Animations.Placeholders.Idle,
        Enum.AnimationPriority.Action,
        true
    )
end

local function updateShell(visualModel: Model, replica: ReplicaClient.Replica)
    local existingShell = visualModel:FindFirstChild(SHELL_NAME)
    if existingShell then
        existingShell:Destroy()
    end

    for _, basePart in visualModel:GetDescendants() do
        if basePart:IsA("BasePart") and basePart:GetAttribute("Transparency") then
            basePart.Transparency = basePart:GetAttribute("Transparency")
        end

        if
            (basePart:IsA("ParticleEmitter") or basePart:IsA("Beam") or basePart:IsA("Trail"))
            and basePart:GetAttribute("Enabled")
        then
            if replica.Data.TraitAuraHidden then
                basePart.Enabled = false
            else
                basePart.Enabled = basePart:GetAttribute("Enabled")
            end
        end
    end

    if not replica.Data.Transformation or replica.Data.SkinName then
        return
    end
    local sourceModel = AssetLoader:GetAssetModel(replica.Data.Transformation, replica.Data.UnitData, "Unit")
    if not sourceModel then
        return
    end

    for _, basePart in visualModel:GetDescendants() do
        if basePart:IsA("BasePart") then
            basePart:SetAttribute("Transparency", basePart.Transparency)
            basePart.Transparency = 1
        end

        if basePart:IsA("ParticleEmitter") or basePart:IsA("Beam") or basePart:IsA("Trail") then
            basePart:SetAttribute("Enabled", basePart.Enabled)
            basePart.Enabled = false
        end
    end

    local trait = replica.Data.UnitData.Trait
    local accessory = replica.Data.AccessoryName
    local shellRig = sourceModel:Clone()
    UnitUtils:TagUnitAura(shellRig)
    UnitUtils:SetupUnitAura(shellRig, trait)
    UnitUtils:SetupUnitAccessory(shellRig, accessory)

    shellRig.Name = SHELL_NAME
    shellRig:ScaleTo(visualModel:GetScale())
    shellRig:PivotTo(visualModel:GetPivot())
    shellRig.Parent = visualModel

    for i, v: BasePart in shellRig:QueryDescendants("BasePart") do
        v.CanCollide = false
        v.CanQuery = false
        v.Anchored = false
        v.Massless = true
    end

    local humanoid = shellRig:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid.Parent = nil
    end

    for _, partName in WELDED_PARTS do
        local originalPart = visualModel:FindFirstChild(partName)
        if not originalPart then
            continue
        end

        -- local oldWeld = originalPart:FindFirstChildOfClass("WeldConstraint") if oldWeld
        -- then oldWeld:Destroy() end

        local shellPart = shellRig:FindFirstChild(partName)
        if not shellPart then
            continue
        end

        local weld = Instance.new("Weld")
        weld.Part0 = originalPart
        weld.Part1 = shellPart
        weld.Parent = originalPart
    end
end

ReplicaClient.OnNew("GameUnit", function(replica: ReplicaClient.Replica)
    -- // Variables
    local playerReplica = Nodes.GET_PLAYER_REPLICA:InvokeSelf(localPlayer)
    if not playerReplica then
        warn(`player replica not found for player {localPlayer.Name}`)
        return
    end

    local otherUnitsEnabled = Nodes.GET_SETTING_VALUE:InvokeSelf("OtherUnitsEnabled")
    replica.Maid:Add(Nodes.BIND_SETTING:InvokeSelf("OtherUnitsEnabled", function(doShow: boolean)
        otherUnitsEnabled = doShow
    end))

    local playerData = playerReplica.Data
    local replicaData = replica.Data
    local initialSpeed = replicaData.Speed
    local unitData = replicaData.UnitData
    local unitName = unitData.Asset
    local unitOwner = replicaData.Owner

    -- // Load Model
    local skinName = replicaData.SkinName
    local accessoryName = replicaData.AccessoryName
    local unitModel, visualmodel = UnitUtils:CreateGameUnitModel(
        unitName,
        replicaData.CFrame,
        TableUtils.Merge(unitData, {
            Skin = skinName,
            Accessory = accessoryName,
            Owner = unitOwner,
            IgnoreIdle = true
        })
    )
    -- CreateGameUnitModel can yield on asset load; a fast replace (e.g. Traitor) may
    -- destroy this replica first and leave the model parented with no maid cleanup.
    if not next(replica) or not replica.Maid or not replica.Maid:IsActive() then
        unitModel:Destroy()
        return
    end
    replica.Maid:Add(unitModel)

    replica:OnSet({ "UnitData", "Trait" }, function(NewTrait)
        local existingAura = visualmodel:FindFirstChild("TraitAura")

        if existingAura then
            existingAura:Destroy()
        end
        UnitUtils:SetupUnitAura(visualmodel, NewTrait)
    end)

    -- // Hide Trait Aura
    visualmodel:SetAttribute("TraitAuraHidden", replica.Data.TraitAuraHidden or nil)
    replica:OnSet({ "TraitAuraHidden" }, function(newValue)
        visualmodel:SetAttribute("TraitAuraHidden", newValue or nil)
    end)

    -- // Transformation
    updateShell(visualmodel, replica)
    replica:OnSet({ "Transformation" }, function(transformationName)
        updateShell(visualmodel, replica)
        visualmodel:SetAttribute("TraitAuraHidden", replica.Data.TraitAuraHidden or nil)
    end)

    -- // Play idle
    local animationTrack = playIdle(visualmodel, replica)
    replica:OnSet({ "IdleAnimationName" }, function()
        stopUnitAnimation(animationTrack)
        animationTrack = nil
        animationTrack = playIdle(visualmodel, replica)
    end)

    -- // Move to
    local moveToMaid = Maid.new()
    replica.Maid:Add(moveToMaid)
    local moveToDestination: CFrame? = nil

    replica:OnSet({ "CFrame" }, function(newCFrame)
        if moveToDestination and newCFrame ~= moveToDestination then
            moveToMaid:Destroy()
            -- CFrame replication moves the outer model next; discard the old walk offset
            -- first.
            visualmodel:PivotTo(unitModel:GetPivot())
        end
    end)

    replica.OnClientEvent:Connect(function(...)
        local args = { ... }
        if args[1] ~= "MoveTo" then
            return
        end
        if not otherUnitsEnabled and unitOwner ~= localPlayer then
            return
        end
        moveToMaid:Destroy()

        local fromCFrame = args[2]
        local toCFrame = args[3]
        moveToDestination = toCFrame
        moveToMaid:Add(function()
            moveToDestination = nil
        end)
        local duration = args[4]
        local _distance = Utils:GetMagnitude(fromCFrame, toCFrame)

        -- Run Animation
        local animationTrack = playUnitAnimation(
            visualmodel,
            "Run",
            Assets.Animations.Placeholders.Run,
            Enum.AnimationPriority.Action4,
            true
        )
        moveToMaid:Add(animationTrack)

        -- Update position
        local startTime = os.clock()

        -- The ignore list, destination ground point and bounding box do not change during
        -- one MoveTo, so resolve them once instead of raycasting for them on every frame
        -- of the walk.
        local ignoreList = UnitUtils:GetRaycastIgnoreList()
        local excludeList = { ignoreList, unitModel }
        local rayOffset = Vector3.new(0, 2, 0)
        local endGround = Utils:GetPositionOnGround(toCFrame.Position, nil, excludeList, rayOffset)
        local bondingBox: BasePart = unitModel:FindFirstChild("BoundingBox") or visualmodel.PrimaryPart
        local heightOffset = CFrame.new(0, bondingBox.Size.Y + 0.5, 0)

        moveToMaid:Add(RunService.RenderStepped:Connect(function()
            local elapsed = os.clock() - startTime
            local alpha = math.clamp(elapsed / duration, 0, 1)

            local currentCFrame: CFrame = fromCFrame:Lerp(toCFrame, alpha)
            local startGround = Utils:GetPositionOnGround(currentCFrame.Position, nil, excludeList, rayOffset)

            local groundCFrame = CFrame.lookAt(startGround, endGround) * heightOffset
            visualmodel:PivotTo(groundCFrame)

            if alpha >= 1 then
                visualmodel:PivotTo(toCFrame)
                moveToMaid:Destroy()

                -- Landing resets the rotation to the placement's; face the target again
                -- (ignored while IsMoving, which turns the unit itself once it clears)
                local targetPosition = Nodes.GET_UNIT_TARGET_POSITION:InvokeSelf(unitModel)
                if targetPosition then
                    Nodes.UNIT_TARGET_POSITION_CHANGED_CLIENT:FireSelf(replica, unitModel, targetPosition, true)
                end
            end
        end))
    end)

    -- // Change highlight color
    local lastVFXTime = tick()
    replica:OnChange(function(action, path, newValue)
        if typeof(newValue) ~= "table" then
            return
        end
        if not newValue.Upgrade then
            return
        end

        if newValue.Upgrade == replica.Data.MaxUpgrade and replica.Data.Owner == localPlayer then
            changeHighlightColor(unitModel, Colors.IndicatorPurple)
        end

        if tick() - lastVFXTime > 0.01 then
            tryCastUpgradeVFX(replica.Data.CFrame)
            lastVFXTime = tick()
        end
    end)

    replica.Maid:Add(Nodes.BIND_SETTING:InvokeSelf("DisplayUnitCircles", function(isEnabled: boolean)
        if isEnabled and replica.Data.Owner == localPlayer and replica.Data.Upgrade == replica.Data.MaxUpgrade then
            changeHighlightColor(unitModel, Colors.IndicatorPurple)
        end
    end))

    if replica.Data.Owner ~= localPlayer then
        changeHighlightColor(unitModel, Colors.IndicatorGreen)
    end

    -- // Scale (replaces the "Tween model size" through "Tween on hover" sections)
    local baseScale = visualmodel:GetScale()
    local hovered = false
    local activeTween: Tween? = nil

    local appliedScale = baseScale
    local scaleValue = Instance.new("NumberValue")
    scaleValue.Value = 0.01
    replica.Maid:Add(scaleValue)

    local function applyScale(newValue: number, exact: boolean?)
        local clamped = math.max(newValue, 0.01)
        if clamped == appliedScale then
            return
        end
        if not exact and math.abs(clamped - appliedScale) < SCALE_APPLY_STEP then
            return
        end
        appliedScale = clamped
        visualmodel:ScaleTo(clamped)
    end

    scaleValue.Changed:Connect(function(newValue)
        applyScale(newValue)
    end)

    local function getTargetScale(): number
        return baseScale * (replica.Data.Scale or 1) + (hovered and 0.1 or 0)
    end

    local function tweenToTarget()
        if activeTween then
            activeTween:Cancel()
        end
        local targetScale = getTargetScale()
        local tween = TweenService:Create(scaleValue, SCALE_TWEEN, { Value = targetScale })
        activeTween = tween
        tween.Completed:Once(function(state: Enum.PlaybackState)
            if state == Enum.PlaybackState.Completed and activeTween == tween then
                applyScale(targetScale, true)
            end
        end)
        tween:Play()
    end

    replica:OnSet({ "Scale" }, tweenToTarget)

    -- // Intro tween (also correctly targets replica scale if it arrived pre-set)
    tweenToTarget()

    -- // Tween on hover
    replica.Maid:Add(Nodes.ADD_HOVER_BEGAN_CALLBACK:InvokeSelf(unitModel, function()
        if not Nodes.IS_HOVER_HIGHLIGHT_ENABLED:InvokeSelf() then
            return
        end
        hovered = true
        tweenToTarget()
    end))

    replica.Maid:Add(Nodes.ADD_HOVER_ENDED_CALLBACK:InvokeSelf(unitModel, function()
        hovered = false
        tweenToTarget()
    end))

    replica.Maid:Add(Nodes.FREECAM_ENABLED:GetSignal():Connect(function()
        if hovered then
            hovered = false
            tweenToTarget()
        end
    end))

    -- // Send model loaded signal
    Nodes.CLIENT_UNIT_MODEL_LOADED:FireSelf(unitModel, replica)

    if not replicaData.DisablePlacementSound and os.clock() - lastPlacementSoundTime > PLACEMENT_SOUND_COOLDOWN then
        lastPlacementSoundTime = os.clock()
        Nodes.PLAY_SOUND:FireSelf(SoundService.SFX.Mechanics.PlaceUnit, unitModel)
    end

    -- // Save replica
    unitReplicas[unitModel] = replica

    -- // Cleanup
    replica.Maid:Add(function()
        unitReplicas[unitModel] = nil
    end)
end)

Nodes.PLAY_ANIMATION_CLIENT:Connect(function(...)
    return Utils:PlayAnimation(...)
end)
