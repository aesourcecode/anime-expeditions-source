local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Types = require(Shared:WaitForChild("Types"))

-- Skill
local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local TweenInfo = timeManager.TweenInfo

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    -- Start
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(sound, animationTrack)

    task.wait(0.5)
    local AtInumaki = Meshes.InfrontOfInu:Clone()
    AtInumaki:PivotTo(UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * 1 + Vector3.new(0, 0.5, 0)))
    AtInumaki.Parent = EffectsFolder
    VFXMaid:AddVFX(AtInumaki)
    timeManager:Emit(AtInumaki)

    task.wait(0.1)
    local Twist = Meshes.MainFX:Clone()
    Twist:PivotTo(UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * 4 + Vector3.new(0, 1.5, 0)))
    Twist.Parent = EffectsFolder
    VFXMaid:AddVFX(Twist)
    timeManager:Emit(Twist)
    task.wait(1)
end

return Skill
