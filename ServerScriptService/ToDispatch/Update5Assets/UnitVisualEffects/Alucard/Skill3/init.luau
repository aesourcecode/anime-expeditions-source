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

    local function emitAtRoot(effect: PVInstance): PVInstance
        return SkillVFXUtils:Emit(params, effect, rootPart:GetPivot() + Vector3.new(0, OFFSET_Y, 0))
    end

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false))

    emitAtRoot(meshes.Start)

    -- One effect for both shots, its parts emitted in turn
    task.wait(1)
    local shots = SkillVFXUtils:Spawn(params, meshes.Shots, rootPart:GetPivot() + Vector3.new(0, OFFSET_Y, 0))
    particles:AbsoluteEmit(shots.One)

    task.wait(0.35)
    particles:AbsoluteEmit(shots.Two)

    task.wait(0.35)
    emitAtRoot(meshes.Grab)

    task.wait(0.2)
    emitAtRoot(meshes.Grab2)

    task.wait(0.2)
    emitAtRoot(meshes.FloodPillar)

    task.wait(0.2)
    local burst = emitAtRoot(meshes.Emit)

    task.wait(0.8)
    particles:AbsoluteEmit(burst)
end

return Skill
