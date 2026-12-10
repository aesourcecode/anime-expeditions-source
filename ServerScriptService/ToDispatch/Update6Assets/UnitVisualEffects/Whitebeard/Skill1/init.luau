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

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false))

    task.wait(0.2)
    SkillVFXUtils:Emit(params, meshes.Charge, rootPart:GetPivot())

    task.wait(1.8)
    SkillVFXUtils:Emit(params, meshes.Slash, rootPart:GetPivot())

    task.wait(0.15)
    SkillVFXUtils:Emit(params, meshes.Fire, rootPart:GetPivot())

    task.wait(0.1)
    SkillVFXUtils:Emit(params, meshes.RowOfImpacts, rootPart:GetPivot())
end

return Skill
