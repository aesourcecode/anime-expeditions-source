local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = ReplicatedStorage:WaitForChild("Assets")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local TableUtils = require(Shared:WaitForChild("Utils"):WaitForChild("Table"))

local UnitUtils = require(Shared:WaitForChild("UnitUtils"))
local Utils = require(Shared:WaitForChild("Utils"))
local unitReplicas = require(Shared:WaitForChild("UnitReplicas"))

local DISABLED_CFRAME = CFrame.new(1e9, 1e9, 1e9)
local MAX_UPGRADE_HIGHLIGHT_COLOR = Color3.new(0.443137, 0.345098, 1)
local OTHER_UNIT_HIGHLIGHT_COLOR = Color3.new(0.419608, 1, 0.466667)
local SCALE_APPLY_STEP = 0.015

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
            part.Color = replicaData.Owner == Player and Color3.new(0.309804, 1, 0.768627) or OTHER_UNIT_HIGHLIGHT_COLOR
            part.Material = Enum.Material.ForceField

            if part.Transparency == 0 then
                part.Transparency = 0.2
            end
        end

        if part:IsA("MeshPart") and part.TextureID then
            part.TextureID = ""
        end

        if part:FindFirstChildOfClass("SurfaceAppearance") then
            part:FindFirstChildOfClass("SurfaceAppearance"):Destroy()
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
    model: Model,
    animationName: string,
    fallbackAnimation: Animation?,
    priority: Enum.AnimationPriority,
    looped: boolean
)
    local unitAnimationRigs = {}
    for _, descendant in model:GetDescendants() do
        if descendant:IsA("Model") and descendant:HasTag("UnitAnimationRig") then
            table.insert(unitAnimationRigs, descendant)
        end
    end

    if #unitAnimationRigs <= 0 then
        local animDir = model:FindFirstChild("Animations", true)
        local animation = animDir and animDir:FindFirstChild(animationName) or fallbackAnimation
        if not animation then
            return
        end
        return Utils:PlayAnimation(model, animation, priority, looped)
    end

    local tracks = {}
    for _, rig in unitAnimationRigs do
        local animDir = rig:FindFirstChild("Animations")
        local animation = animDir and animDir:FindFirstChild(animationName) or fallbackAnimation
        if not animation then
            continue
        end

        local track = Utils:PlayAnimation(rig, animation, priority, looped)
        if track then
            table.insert(tracks, track)
        end
    end
    return tracks
end

local function stopUnitAnimation(animationTracks)
    if not animationTracks then
        return
    end

    if typeof(animationTracks) ~= "table" then
        animationTracks = { animationTracks }
    end

    for _, animationTrack in animationTracks do
        if not animationTrack then
            continue
        end
        animationTrack:Stop()
        animationTrack:Destroy()
    end
end

local function playIdle(visualModel: Model, replica: ReplicaClient.Replica)
    local replicaData = replica.Data
    local animationName = replicaData.IdleAnimationName or "Idle"

    return playUnitAnimation(
        visualModel,
        animationName,
        Assets.Animations.Placeholders.Idle,
        Enum.AnimationPriority.Idle,
        true
    )
end

ReplicaClient.OnNew("GamePhantom", function(replica: ReplicaClient.Replica)
    -- // Variables
    local playerReplica = Nodes.GET_PLAYER_REPLICA:InvokeSelf(Player)
    if not playerReplica then
        warn(`player replica not found for player {Player.Name}`)
        return
    end

    local playerData = playerReplica.Data
    local replicaData = replica.Data
    local initialSpeed = replicaData.Speed
    local cframe = replicaData.CFrame
    local unitData = replicaData.UnitData
    local unitName = unitData.Asset
    local unitOwner = replicaData.Owner

    local fakeCFrame = cframe
    local otherUnitsEnabled = true

    -- // Load Model
    local skinName = replicaData.SkinName
    local accessoryName = replicaData.AccessoryName
    local unitModel, visualmodel = UnitUtils:CreateGameUnitModel(
        unitName,
        fakeCFrame,
        TableUtils.Merge(unitData, {
            Skin = skinName,
            Accessory = accessoryName,
            Owner = unitOwner,
            IgnoreIdle = true
        })
    )
    replica.Maid:Add(unitModel)

    replica.Maid:Add(Nodes.BIND_SETTING:InvokeSelf("OtherUnitsEnabled", function(doShow: boolean)
        otherUnitsEnabled = doShow
        fakeCFrame = (unitOwner ~= Player and not otherUnitsEnabled) and DISABLED_CFRAME or cframe
        unitModel:PivotTo(fakeCFrame)
        visualmodel:PivotTo(fakeCFrame)
    end))

    if replicaData.IsPhantom then
        makePhantom(visualmodel, replicaData)
    end

    -- // Play Idle
    local animationTrack = playIdle(visualmodel, replica)
    replica:OnSet({ "IdleAnimationName" }, function()
        stopUnitAnimation(animationTrack)
        animationTrack = nil
        animationTrack = playIdle(visualmodel, replica)
    end)

    -- // Change highlight color
    replica:OnChange(function(action, path, newValue)
        if typeof(newValue) ~= "table" then
            return
        end
        if not newValue.Upgrade then
            return
        end

        if newValue.Upgrade == replica.Data.MaxUpgrade and replica.Data.Owner == Player then
            changeHighlightColor(unitModel, MAX_UPGRADE_HIGHLIGHT_COLOR)
        end
    end)

    if replica.Data.Owner ~= Player then
        changeHighlightColor(unitModel, OTHER_UNIT_HIGHLIGHT_COLOR)
    end

    -- // Tween model size
    local originalScale = visualmodel:GetScale()
    local increasedScale = originalScale + 0.1
    visualmodel:ScaleTo(increasedScale)

    local tweenInfo = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    local value = Instance.new("NumberValue")

    local appliedScale = increasedScale
    local tween = TweenService:Create(value, tweenInfo, { Value = originalScale })
    tween:Play()

    value.Changed:Connect(function(newValue)
        local clamped = math.max(newValue, 0.01)
        if math.abs(clamped - appliedScale) < SCALE_APPLY_STEP then
            return
        end
        appliedScale = clamped
        visualmodel:ScaleTo(clamped)
    end)

    tween.Completed:Once(function()
        if appliedScale ~= originalScale then
            appliedScale = originalScale
            visualmodel:ScaleTo(originalScale)
        end
        value:Destroy()
    end)

    -- // Send model loaded signal
    Nodes.CLIENT_PHANTOM_MODEL_LOADED:FireSelf(unitModel, replica)
    Nodes.PLAY_SOUND:FireSelf(SoundService.SFX.Mechanics.PlaceUnit, unitModel)

    -- // Save replica
    unitReplicas[unitModel] = replica

    -- // Cleanup
    replica.Maid:Add(function()
        unitReplicas[unitModel] = nil
    end)
end)
