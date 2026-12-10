local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Types = require(Shared:WaitForChild("Types"))
local task = task
local TweenInfo = TweenInfo

-- Skill
local Skill = {}

Skill.Information = {
    DelayBeforeAttack = 0.2,
    DelayAfterAttack = 1,

    DelayBetweenTicks = 1.5 / 5,
    Ticks = 6
}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = params.TimeManager.task
    local TweenInfo = params.TimeManager.TweenInfo

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame

    local SavedDirection = UnitRootPartCFrame.LookVector
    local VFXMaid = params.VFXMaid

    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:AddVFX(sound)

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Attack1, Enum.AnimationPriority.Action2, false)
    VFXMaid:AddVFX(animationTrack)

    task.wait(0.2)

    local Blows = Meshes.Attack1.Barrage:Clone()
    Blows.Parent = EffectsFolder
    Blows:PivotTo(UnitRootPartCFrame)
    timeManager:Debris(Blows, 4)
    timeManager:Emit(Blows)
    VFXMaid:AddVFX(Blows)
    task.wait(1)
end

return Skill
