local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")

-- Custom modules/functions
local Utils = require(Shared:WaitForChild("Utils"))
local Types = require(Shared:WaitForChild("Types"))

-- Skill
local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local TweenInfo = timeManager.TweenInfo
    local TweenService = timeManager.TweenService

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    -- Start
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Attack1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(sound, animationTrack)

    local right = Utils:Weld(Meshes.LightningSlashRight:Clone(), unit["Right Arm"])
    VFXMaid:AddVFX(right)
    timeManager:Emit(right)

    local left = Utils:Weld(Meshes.LightningSlashLeft:Clone(), unit["Left Arm"])
    VFXMaid:AddVFX(left)
    timeManager:Emit(left)

    local middle = timeManager:CastVFX(Meshes.LightningSlashMiddle, UnitRootPartCFrame)
    VFXMaid:AddVFX(middle)

    local info = TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
    local tween = TweenService:Create(middle.LightningSlashMiddle.distort.Start, info, { Size = Vector3.new(0, 0, 0) })
    tween:Play()

    local info = TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
    local tween = TweenService:Create(middle.LightningSlashMiddle.distort.End, info, { Size = Vector3.new(0, 0, 0) })
    tween:Play()

    task.wait(1.1)
    local info = TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
    local direction = (TargetRootPartCFrame.Position - UnitRootPartCFrame.Position).Unit
    direction *= Vector3.new(1, 0, 1)

    local magnitude = (TargetRootPartCFrame.Position - UnitRootPartCFrame.Position).Magnitude * 0.93
    local goalCFrame = UnitRootPartCFrame + (direction * magnitude)
    local tween = TweenService:Create(UnitRootPart, info, { CFrame = goalCFrame })
    tween:Play()
    VFXMaid:AddVFX(tween)

    task.wait(0.2)

    local LightningLinger = timeManager:CastVFX(Meshes.LightningLinger, goalCFrame)
    VFXMaid:AddVFX(LightningLinger)

    local LightningLinger2 = timeManager:CastVFX(Meshes.LightningLinger2, goalCFrame)
    VFXMaid:AddVFX(LightningLinger2)

    local LightningSlash = timeManager:CastVFX(Meshes.LightningSlash, goalCFrame * CFrame.Angles(math.rad(-90), 0, 0))
    VFXMaid:AddVFX(LightningSlash)

    local Fire = timeManager:CastVFX(
        Meshes.Fire,
        goalCFrame * CFrame.Angles(math.rad(90), math.rad(180), 0) * CFrame.new(0, 3, 0)
    )
    VFXMaid:AddVFX(Fire)
    middle:Destroy()

    task.wait(0.8)
    local TP = timeManager:CastVFX(Meshes.Fire, UnitRootPartCFrame)
    VFXMaid:AddVFX(TP)

    task.wait(0.05)
    UnitRootPart.CFrame = UnitRootPartCFrame

    task.wait(0.05)
    local TP = timeManager:CastVFX(Meshes.Fire, UnitRootPartCFrame)
    VFXMaid:AddVFX(TP)
end

return Skill
