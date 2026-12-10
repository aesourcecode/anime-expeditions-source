local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local GROUND_DROP = 1
local FLAME_LIFT = 0.5
local FLAME_AHEAD = 4.5

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false))
    SkillVFXUtils:PlaySound(params, sounds, rootPart)

    timeManager:Wait(0.3)
    SkillVFXUtils:Emit(params, meshes.Jump, params.UnitCFrame - Vector3.new(0, GROUND_DROP, 0))

    timeManager:Wait(0.15)
    SkillVFXUtils:EmitOn(params, meshes.Charge, unit.Head)

    timeManager:Wait(0.4)
    local rootCFrame = rootPart.CFrame
    local flame = SkillVFXUtils:Emit(
        params,
        meshes.FlameThrowHold,
        rootCFrame + Vector3.new(0, FLAME_LIFT, 0) + rootCFrame.LookVector * FLAME_AHEAD
    )

    timeManager:Wait(1)
    SkillVFXUtils:Emit(params, meshes.FireballImpact, flame.Bottom.CFrame)
    timeManager:Wait(1.35)
end

return Skill
