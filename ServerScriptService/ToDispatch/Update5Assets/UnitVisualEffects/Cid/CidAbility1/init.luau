local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local OFFSET_Y = 0.25 -- studs above his root, where the effects were built

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local particles = timeManager:GetParticles()
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart

    SkillVFXUtils:PlaySound(params, sounds, rootPart)

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false))

    -- One effect for the whole skill, its parts emitted in turn
    local vfx = SkillVFXUtils:Spawn(params, meshes.VFX, rootPart:GetPivot() + Vector3.new(0, OFFSET_Y, 0))

    task.wait(0.45)
    particles:AbsoluteEmit(vfx.Charge)

    task.wait(1.85)
    particles:AbsoluteEmit(vfx.Nuke)

    task.wait(1)
    particles:AbsoluteEmit(vfx.FloorImpact)
end

return Skill
