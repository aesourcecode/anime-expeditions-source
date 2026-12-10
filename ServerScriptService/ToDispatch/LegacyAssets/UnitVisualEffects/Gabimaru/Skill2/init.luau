local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local THROW_TIME = 0.25
local HIT_AFTER = 0.2

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local particles = timeManager:GetParticles()
    local vfxMaid = params.VFXMaid

    local rootPart = unit.PrimaryPart :: BasePart
    local unitCFrame = params.UnitCFrame
    local targetCFrame = params.TargetCFrame

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Attack2, Enum.AnimationPriority.Action3, false))
    SkillVFXUtils:PlaySound(params, sounds, rootPart)

    timeManager:Wait(0.67)
    SkillVFXUtils:Emit(params, meshes.Shoot, unitCFrame)
    local rock = SkillVFXUtils:Spawn(params, meshes.Largefirerock, unitCFrame * CFrame.new(0, 1, -1)) :: BasePart
    SkillVFXUtils:Tween(params, rock, THROW_TIME, { CFrame = targetCFrame }, Enum.EasingStyle.Sine)

    timeManager:Wait(HIT_AFTER)
    SkillVFXUtils:Emit(params, meshes.Hit, targetCFrame)
    particles:AbsoluteDisable(rock)
    rock.Transparency = 1
end

return Skill
