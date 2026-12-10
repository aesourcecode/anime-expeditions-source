local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local Skill = {}

function Skill:Start(unit: any, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local forge = timeManager:GetForge()
    local task = timeManager.task
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart

    SkillVFXUtils:PlaySound(params, sounds, rootPart)
    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Activate, Enum.AnimationPriority.Action3, false))

    local rightPistol = unit:WaitForChild("RightPistol")
    local leftPistol = unit:WaitForChild("LeftPistol")

    local rightPistolSpin = rightPistol:WaitForChild("spin")
    local leftShoot = leftPistol:WaitForChild("shoot")
    local rightShoot = rightPistol:WaitForChild("shoot")

    local function shoot(muzzle: Instance)
        forge:Emit(muzzle)
        -- Bullet's pivot already holds its offset from the root part. Scaled with the
        -- hitbox, so the 5th attack's bonus AOE shows (StarrkPassive2)
        SkillVFXUtils:ForgeEmitAt(forge, meshes.Bullet, workspace.CurrentCamera, rootPart.CFrame, params.HitboxScale)
    end

    task.wait(29 / 60)
    forge:Emit(rightPistolSpin)

    task.wait(151 / 60)
    shoot(leftShoot)

    task.wait(22 / 60)
    shoot(rightShoot)

    task.wait(23 / 60)
    shoot(leftShoot)

    task.wait(22 / 60)
    shoot(rightShoot)

    task.wait(22 / 60)
    shoot(leftShoot)
end

return Skill
