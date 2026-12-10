local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local GROUND_DROP = 1

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local vfxMaid = params.VFXMaid

    local drop = Vector3.new(0, GROUND_DROP, 0)

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill2, Enum.AnimationPriority.Action3, false))
    SkillVFXUtils:PlaySound(params, sounds, unit.PrimaryPart)

    timeManager:Wait(1)
    SkillVFXUtils:Emit(params, meshes.AmeterasuStart, params.UnitCFrame - drop)

    timeManager:Wait(1)
    SkillVFXUtils:Emit(params, meshes.AmeterasuImpact, params.TargetCFrame - drop)
    timeManager:Wait(1)
end

return Skill
