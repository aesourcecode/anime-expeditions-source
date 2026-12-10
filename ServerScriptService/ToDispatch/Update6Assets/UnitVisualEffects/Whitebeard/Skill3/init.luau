local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local animations = script:WaitForChild("Animations")

local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))
local Types = require(Shared:WaitForChild("Types"))

local IMPACT_LIFT = 0.15

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart
    local leftArm = unit["Left Arm"] :: BasePart
    local rightArm = unit["Right Arm"] :: BasePart

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false))

    task.wait(0.2)
    SkillVFXUtils:EmitOn(params, meshes.ArmCharge, leftArm)
    SkillVFXUtils:EmitOn(params, meshes.ArmCharge, rightArm)
    SkillVFXUtils:Emit(params, meshes.Charge, rootPart:GetPivot())
    SkillVFXUtils:Emit(params, meshes.Start, rootPart:GetPivot())

    task.wait(2.15)
    SkillVFXUtils:Emit(params, meshes.BigImpact, rootPart:GetPivot() + Vector3.new(0, IMPACT_LIFT, 0))
end

return Skill
