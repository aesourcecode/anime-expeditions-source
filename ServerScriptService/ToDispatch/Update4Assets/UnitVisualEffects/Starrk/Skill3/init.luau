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
    local forge = timeManager:GetForge()
    local task = timeManager.task
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart

    SkillVFXUtils:PlaySound(params, sounds, rootPart)
    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Activate, Enum.AnimationPriority.Action3, false))

    local rightShoot = unit:WaitForChild("RightPistol"):WaitForChild("shoot")

    task.wait(55 / 60)
    SkillVFXUtils:ForgeEmitAt(forge, meshes.Flashstep, rootPart)

    task.wait((63 - 55) / 60)
    forge:Emit(rightShoot)
    -- Scaled with the hitbox, so the 5th attack's bonus AOE shows (StarrkPassive2)
    SkillVFXUtils:ForgeEmitAt(forge, meshes.Shootenable, workspace.CurrentCamera, rootPart.CFrame, params.HitboxScale)
end

return Skill
