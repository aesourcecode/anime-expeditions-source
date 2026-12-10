local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local Skill = {}

-- Blossoming Slash is a 200 degree cone from his own spot, so he slashes there instead of
-- teleporting to the target like Skill1/Skill2
function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local particles = timeManager:GetParticles()
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart

    SkillVFXUtils:PlaySound(params, sounds, rootPart)
    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false))

    task.wait(1.05)
    local slashes = SkillVFXUtils:Spawn(params, meshes.Slashs, rootPart:GetPivot())
    particles:AbsoluteEmit(slashes.Slashs)
    task.wait(0.5)
    particles:AbsoluteEmit(slashes.Slashs1)

    task.wait(0.4)
end

return Skill
