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

    local rootPart = (unit :: any).HumanoidRootPart :: BasePart

    SkillVFXUtils:PlaySound(params, sounds, rootPart)

    local function emitAtRoot(effect: PVInstance): PVInstance
        return SkillVFXUtils:Emit(params, effect, rootPart:GetPivot() + Vector3.new(0, OFFSET_Y, 0))
    end

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false))

    task.wait(0.6)
    emitAtRoot(meshes.Enable)

    -- Four shots, alternating between the two guns
    task.wait(0.9)
    local shot = emitAtRoot(meshes.Shot)

    task.wait(0.3)
    local shotTwo = emitAtRoot(meshes.Shot2)

    task.wait(0.4)
    particles:AbsoluteEmit(shot)

    task.wait(0.4)
    particles:AbsoluteEmit(shotTwo)
end

return Skill
