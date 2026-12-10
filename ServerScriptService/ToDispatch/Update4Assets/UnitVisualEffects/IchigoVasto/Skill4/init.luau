local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local vfxMaid = params.VFXMaid

    local rootPart = unit.PrimaryPart :: BasePart

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill4, Enum.AnimationPriority.Action3, false))

    task.wait(0.7)
    SkillVFXUtils:PlaySound(params, sounds, rootPart)

    task.wait(0.9)
    SkillVFXUtils:Emit(params, meshes.FX, rootPart.CFrame)

    task.wait(3.6)
end

return Skill
