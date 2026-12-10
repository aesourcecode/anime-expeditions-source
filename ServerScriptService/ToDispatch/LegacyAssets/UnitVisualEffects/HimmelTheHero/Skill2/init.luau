local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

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
    local animationTrack = timeManager:PlayAnimation(
        unit,
        Animations:FindFirstChildOfClass("Animation"),
        Enum.AnimationPriority.Action3,
        false
    )
    VFXMaid:GiveTasks(sound, animationTrack)

    Utils:ToggleTrail(unit, true)
    VFXMaid:GiveTask(function()
        Utils:ToggleTrail(unit, false)
    end)

    task.wait(0.4)
    local Dashandcharge = Meshes.Attack2.Athimmalbimmel:Clone()
    Dashandcharge.Parent = EffectsFolder
    Dashandcharge:PivotTo(UnitRootPartCFrame)
    timeManager:Toggle(Dashandcharge.HimmelCharge, true)
    VFXMaid:AddVFX(Dashandcharge)

    task.wait(0.8)
    timeManager:AdjustAnimationTrack(animationTrack, 1.4)
    timeManager:Emit(Dashandcharge.dash)
    timeManager:Toggle(Dashandcharge.HimmelCharge, false)

    local info = TweenInfo.new(0.45, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
    local magnitude = (TargetRootPartCFrame.Position - UnitRootPartCFrame.Position).Magnitude * 0.8
    local direction = (TargetRootPartCFrame.Position - UnitRootPartCFrame.Position).Unit * Vector3.new(1, 0, 1)
    local goalCFrame = UnitRootPartCFrame + (direction * magnitude)

    local tween = TweenService:Create(UnitRootPart, info, { CFrame = goalCFrame })
    tween:Play()

    task.wait(0.5)
    timeManager:AdjustAnimationTrack(animationTrack, 1)

    local Slashimpacts = Meshes.Attack2.Himmelotherslashes:Clone()
    Slashimpacts.Parent = EffectsFolder
    Slashimpacts:PivotTo(goalCFrame * CFrame.new(0, 0.5, 0))
    timeManager:Emit(Slashimpacts.lashodwn)
    VFXMaid:AddVFX(Slashimpacts)

    task.wait(0.7)
    timeManager:Emit(Slashimpacts.Second)

    task.wait(0.6)
    local Tp = Meshes.Attack2.HimmelTP:Clone()
    Tp.Parent = EffectsFolder
    Tp.Position = goalCFrame.Position
    VFXMaid:AddVFX(Tp)
    timeManager:Emit(Tp)

    task.wait(0.05)
    UnitRootPart.CFrame = UnitRootPartCFrame

    task.wait(0.05)
    Tp.Position = UnitRootPartCFrame.Position
    timeManager:Emit(Tp)
end

return Skill
