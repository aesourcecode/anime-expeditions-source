local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

-- Zero Machine Gun ($StarrkAbility1): Skill3's flashstep and shot, holding the shot pose
-- while he fires. Persistent; Duration is the firing time, and the server starts this so
-- the shot frame lands on the first tick
local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local forge = timeManager:GetForge()
    local task = timeManager.task
    local vfxMaid = params.VFXMaid
    local fireDuration = params.Duration or 8

    local rootPart = unit.HumanoidRootPart :: BasePart

    SkillVFXUtils:PlaySound(params, sounds, rootPart)

    local track = timeManager:PlayAnimation(unit, animations.Activate, Enum.AnimationPriority.Action3, false)
    vfxMaid:GiveTasks(track)

    local rightShoot = unit:WaitForChild("RightPistol"):WaitForChild("shoot")

    task.wait(55 / 60)
    SkillVFXUtils:ForgeEmitAt(forge, meshes.Flashstep, rootPart)

    task.wait((63 - 55) / 60)

    -- Through the time manager: it restores a track's speed whenever game speed changes,
    -- which would undo a plain track:AdjustSpeed(0)
    if track then
        timeManager:AdjustSpeed(track, 0)
    end
    forge:Emit(rightShoot)
    SkillVFXUtils:ForgeEmitAt(forge, meshes.Shootenable, workspace.CurrentCamera, rootPart.CFrame)

    task.wait(fireDuration)
    if track then
        timeManager:AdjustSpeed(track, 1)
    end
end

return Skill
