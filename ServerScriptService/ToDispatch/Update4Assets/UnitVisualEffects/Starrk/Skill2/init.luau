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

    local enemyPosition = (params.TargetCFrame or rootPart.CFrame * CFrame.new(0, 0, -10)).Position

    local leftShoot = unit:WaitForChild("LeftPistol"):WaitForChild("shoot")
    local rightShoot = unit:WaitForChild("RightPistol"):WaitForChild("shoot")

    local function shoot(...: Instance)
        for _, muzzle in { ... } do
            forge:Emit(muzzle)
        end
        -- Scaled with the hitbox, so the 5th attack's bonus AOE shows (StarrkPassive2)
        SkillVFXUtils:ForgeEmitAt(
            forge,
            meshes.Portal,
            workspace.CurrentCamera,
            CFrame.new(enemyPosition + Vector3.yAxis * 15),
            params.HitboxScale
        )
        SkillVFXUtils:ForgeEmitAt(
            forge,
            meshes.Explosion,
            workspace.CurrentCamera,
            CFrame.new(enemyPosition - Vector3.yAxis * 2.8),
            params.HitboxScale
        )
    end

    task.wait(65 / 60)
    shoot(leftShoot)

    task.wait((108 - 65) / 60)
    shoot(leftShoot)

    task.wait((159 - 108) / 60)
    shoot(leftShoot)

    task.wait((208 - 159) / 60)
    shoot(leftShoot)

    task.wait((282 - 208) / 60)
    shoot(leftShoot, rightShoot)
end

return Skill
