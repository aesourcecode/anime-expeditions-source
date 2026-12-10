local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local FIRE_TIME = 1

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local particles = timeManager:GetParticles()
    local vfxMaid = params.VFXMaid

    local rootPart = unit.PrimaryPart :: BasePart

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Attack3, Enum.AnimationPriority.Action3, false))
    SkillVFXUtils:PlaySound(params, sounds, rootPart)

    timeManager:Wait(0.67)
    -- Its emitters are built switched on, so it plays from the moment it's placed
    local fire = SkillVFXUtils:Spawn(params, meshes.Fire, params.UnitCFrame)

    timeManager:Wait(FIRE_TIME)
    particles:AbsoluteDisable(fire)
end

return Skill
