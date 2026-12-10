local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local animations = script:WaitForChild("Animations")

local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))
local Types = require(Shared:WaitForChild("Types"))

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart
    local leftArm = unit["Left Arm"] :: BasePart

    local animationTrack = timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false)
    vfxMaid:GiveTasks(animationTrack)

    task.wait(0.25)
    SkillVFXUtils:EmitOn(params, meshes.ArmCharge, leftArm)

    task.wait(0.15)
    SkillVFXUtils:Emit(params, meshes.Charge, rootPart:GetPivot())

    task.wait(1.45)
    SkillVFXUtils:Emit(params, meshes.LinePunch, rootPart:GetPivot())
    animationTrack:Stop()
end

return Skill
