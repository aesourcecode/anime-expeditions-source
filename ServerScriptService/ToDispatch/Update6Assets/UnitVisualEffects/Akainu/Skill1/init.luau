local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local animations = script:WaitForChild("Animations")

local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))
local Types = require(Shared:WaitForChild("Types"))

local TARGET_DROP = 1.5

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action, false))

    task.wait(0.383)
    SkillVFXUtils:Emit(params, meshes.Hand1, rootPart.CFrame)

    task.wait(0.184)
    SkillVFXUtils:Emit(params, meshes.Hand2, rootPart.CFrame)

    task.wait(0.35)
    SkillVFXUtils:Emit(params, meshes.Target, params.TargetCFrame * CFrame.new(0, -TARGET_DROP, 0))

    task.wait(0.466)
    SkillVFXUtils:Emit(params, meshes.Impact, rootPart.CFrame)
end

return Skill
