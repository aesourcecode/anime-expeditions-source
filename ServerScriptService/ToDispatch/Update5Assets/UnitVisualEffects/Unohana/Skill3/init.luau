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
    local particles = timeManager:GetParticles()
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart

    SkillVFXUtils:PlaySound(params, sounds, rootPart)

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false))

    task.wait(0.5)
    -- One effect for the whole skill, its parts emitted in turn
    local fx = SkillVFXUtils:Spawn(params, meshes.FX, rootPart:GetPivot())
    particles:AbsoluteEmit(fx.Main)

    task.wait(1.25)
    particles:AbsoluteEmit(fx.Stab)

    task.wait(1.25)
    particles:AbsoluteEmit(fx.Stab)

    task.wait(0.7)
    particles:AbsoluteEmit(fx.Stabl)
end

return Skill
