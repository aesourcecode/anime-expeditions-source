local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local OFFSET_Y = 0.25 -- studs above his root, where the effects were built
local SLASH_AHEAD = 1

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart
    local rootCFrame = rootPart.CFrame
    local lift = Vector3.new(0, OFFSET_Y, 0)

    SkillVFXUtils:PlaySound(params, sounds, rootPart)

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false))

    task.wait(1.15)
    SkillVFXUtils:Emit(params, meshes.Slash1, rootCFrame + rootCFrame.LookVector * SLASH_AHEAD + lift)

    task.wait(0.85)
    SkillVFXUtils:Emit(params, meshes.Pillar, rootCFrame + lift)
end

return Skill
