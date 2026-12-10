local PlayerService = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local AssetLoader = require(Shared:WaitForChild("AssetLoader"))
local GeneralUtils = require(Shared:WaitForChild("Utils"))
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

local CurrentCamera = game.Workspace.CurrentCamera
local LocalPlayer = PlayerService.LocalPlayer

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
        if not fallbackAnimation then
            return
        end
        return GeneralUtils:PlayAnimation(model, fallbackAnimation, priority, looped)
    end

    local tracks = {}
    for _, rig in unitAnimationRigs do
        local animations = rig:FindFirstChild("Animations")
        local animation = animations and animations:FindFirstChild(animationName) or fallbackAnimation
        if not animation then
            continue
        end

        local track = GeneralUtils:PlayAnimation(rig, animation, priority, looped)
        if track then
            table.insert(tracks, track)
        end
    end
    return tracks
end

local function displayUnit(unitName: string, unitData: {}?, extraData: {}?)
    local unitModel = AssetLoader:GetAssetModel(unitName, unitData, extraData)
    if not unitModel then
        warn("gulp")
        return
    end

    local newMaid = Maid.new()

    -- Setup model
    local modelToUse = unitModel:Clone()
    modelToUse.Parent = game.Workspace.CurrentCamera
    modelToUse.PrimaryPart.Anchored = true
    local animations = modelToUse:FindFirstChild("Animations")
    playUnitAnimation(
        modelToUse,
        "Idle",
        animations and animations:FindFirstChild("Idle"),
        Enum.AnimationPriority.Action3,
        true
    )
    GeneralUtils:MakeNonCollideable(modelToUse)
    GeneralUtils:SetCollisionGroup(modelToUse, "Player")
    GeneralUtils:ToggleShadows(modelToUse, false)
    newMaid:GiveTask(modelToUse)

    for i, v in modelToUse:GetDescendants() do
        if v:IsA("PointLight") then
            v:Destroy()
        end
    end

    -- Disable other ui
    Nodes.HIDE_GUI:FireSelf({ "SharedHUD" }, { "ScreenDim" })
    newMaid:GiveTask(function()
        Nodes.SHOW_GUI:FireSelf()
    end)

    local blur = game.Lighting:FindFirstChildOfClass("BlurEffect")
    if blur and blur.Enabled then
        blur.Enabled = false
        newMaid:GiveTask(function()
            blur.Enabled = true
        end)
    end

    -- TODO remove later Camera
    local oldFOV = CurrentCamera.FieldOfView
    local oldCameraCFrame = CurrentCamera.CFrame
    CurrentCamera.CameraType = Enum.CameraType.Scriptable
    CurrentCamera.CFrame = CFrame.new(0, 2000, 0)

    newMaid:GiveTask(function()
        CurrentCamera.CameraType = Enum.CameraType.Custom
        CurrentCamera.CFrame = oldCameraCFrame
        CurrentCamera.FieldOfView = oldFOV
    end)

    -- Lighting
    local atmosphere = game.Lighting:FindFirstChild("Atmosphere")
    if atmosphere then
        atmosphere.Parent = game.ReplicatedStorage
        newMaid:GiveTask(function()
            atmosphere.Parent = game.Lighting
        end)
    end

    local oldClockTime = game.Lighting.ClockTime
    local oldLatitude = game.Lighting.GeographicLatitude

    game.Lighting.ClockTime = 14.5
    game.Lighting.GeographicLatitude = 70

    newMaid:GiveTask(function()
        game.Lighting.ClockTime = oldClockTime
        game.Lighting.GeographicLatitude = oldLatitude
    end)

    local gameDoF = game.Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
    if gameDoF and gameDoF.Enabled then
        gameDoF.Enabled = false
        newMaid:GiveTask(function()
            gameDoF.Enabled = true
        end)
    end

    local DoF = Instance.new("DepthOfFieldEffect", CurrentCamera)
    newMaid:GiveTask(DoF)

    -- Create weird ah green screen
    local greenScreen = Instance.new("Part")
    greenScreen.Parent = CurrentCamera
    greenScreen.Size = Vector3.new(1000, 1000, 1)
    greenScreen.Anchored = true
    greenScreen.CanCollide = false
    greenScreen.CastShadow = false
    greenScreen.Transparency = 1

    local attachment = Instance.new("Attachment")
    attachment.Parent = greenScreen

    local pointLight = Instance.new("PointLight")
    pointLight.Parent = attachment
    pointLight.Brightness = 12

    local surfaceGui = Instance.new("SurfaceGui", greenScreen)
    surfaceGui.Face = Enum.NormalId.Back
    surfaceGui.LightInfluence = 0

    local frame = Instance.new("Frame", surfaceGui)
    frame.BackgroundColor3 = Color3.new(0.054902, 0.796078, 0)
    frame.Size = UDim2.fromScale(1, 1)
    newMaid:GiveTask(greenScreen)

    -- Update model pos
    local offset = CFrame.new()
    local _isHolding = false

    newMaid:GiveTask(RunService.RenderStepped:Connect(function()
        local origin = CurrentCamera.CFrame * CFrame.new(0, 0, -10)
        local goalCFrame = CFrame.lookAt(origin.Position, CurrentCamera.CFrame.Position)
        modelToUse:PivotTo(goalCFrame * offset)
        greenScreen.CFrame = CurrentCamera.CFrame * CFrame.new(0, 0, -50)
    end))

    -- Input
    local rotationSpeed = 120
    local scrollSpeed = 1
    local isRotatingLeft = false
    local isRotatingRight = false

    local function beginRotation(sign: number)
        return RunService.RenderStepped:Connect(function(dt)
            offset *= CFrame.Angles(0, math.rad(sign * rotationSpeed * dt), 0)
        end)
    end
    local function updateRotation()
        if isRotatingLeft and not isRotatingRight then
            newMaid.RotateConnection = beginRotation(-1)
        elseif isRotatingRight and not isRotatingLeft then
            newMaid.RotateConnection = beginRotation(1)
        else
            newMaid.RotateConnection = nil
        end
    end
    newMaid:GiveTask(Nodes.BIND_INPUT:InvokeSelf("DisplayUnitRotateRight", function(began: boolean)
        isRotatingRight = began
        updateRotation()
    end))

    newMaid:GiveTask(Nodes.BIND_INPUT:InvokeSelf("DisplayUnitRotateLeft", function(began: boolean)
        isRotatingLeft = began
        updateRotation()
    end))

    newMaid:GiveTask(UserInputService.InputChanged:Connect(function(input, processed)
        if input.UserInputType == Enum.UserInputType.MouseWheel then
            local scrollDelta = input.Position.Z
            if scrollDelta > 0 then
                CurrentCamera.FieldOfView += scrollSpeed
            elseif scrollDelta < 0 then
                CurrentCamera.FieldOfView -= scrollSpeed
            end
        end
    end))

    -- Disable movement
    newMaid:GiveTask(GeneralUtils:DisableMovement())

    -- TODO it just for making SS of units, so need to rework later Create simple ui
    local screenGui = Instance.new("ScreenGui", LocalPlayer.PlayerGui)
    screenGui.IgnoreGuiInset = true
    newMaid:GiveTask(screenGui)

    local CloseButton = Instance.new("TextButton", screenGui)
    CloseButton.Size = UDim2.fromScale(1, 1)
    CloseButton.BackgroundTransparency = 1
    CloseButton.TextTransparency = 1
    CloseButton.Activated:Connect(function()
        newMaid:Destroy()
    end)

    local disabledVFX = {}
    local hideAuraButton = Instance.new("TextButton", screenGui)
    hideAuraButton.Size = UDim2.fromScale(0.1 / 2, 0.1)
    hideAuraButton.Position = UDim2.fromScale(0, 0.9)
    hideAuraButton.BackgroundTransparency = 0
    hideAuraButton.TextTransparency = 1
    hideAuraButton.Activated:Connect(function()
        if disabledVFX and next(disabledVFX) then
            for i, v in disabledVFX do
                v.Enabled = true
            end
            table.clear(disabledVFX)
            return
        end

        for i, v in modelToUse:GetDescendants() do
            if v:IsA("ParticleEmitter") or v:IsA("Beam") then
                v.Enabled = false
                table.insert(disabledVFX, v)
            end
        end
    end)

    return newMaid
end

Nodes.VIEW_UNIT:Connect(function(unitName, unitData, extraData)
    return displayUnit(unitName, unitData, extraData)
end)

Nodes.VIEW_UNIT_FROM_ID:Connect(function(unitId)
    local replica = Nodes.GET_PLAYER_REPLICA:InvokeSelf(LocalPlayer)
    if not replica then
        return
    end

    local replicaData = replica.Data
    local unitInventoryData = replicaData.UnitData or {}
    local unitData = unitInventoryData[unitId] or {}
    if not unitData then
        return
    end

    local skinInventoryData = replicaData.SkinData or {}
    local skinId = unitData.Skin
    local skinData = skinInventoryData[skinId] or {}
    local skinName = skinData.Asset

    return displayUnit(unitData.Asset, unitData, { Skin = skinName })
end)
