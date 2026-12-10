local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local Skill = {}

-- Dashes up to the enemy, then snaps home. Hits match SkillInfo
-- (AssetInfo/Units/RockLee): Kick at 1.6s, Impact at 2.7s, home at 3.3s
function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart
    local startCFrame = rootPart.CFrame

    SkillVFXUtils:PlaySound(params, sounds, rootPart)
    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false))
    SkillVFXUtils:Dash(params, rootPart, SkillVFXUtils:GetLandingCFrame(params, unit, startCFrame, 4), 1.3)

    task.wait(1.6)
    SkillVFXUtils:Emit(params, meshes.Kick, rootPart:GetPivot())

    task.wait(1.1)
    SkillVFXUtils:Emit(params, meshes.Impact, rootPart:GetPivot())

    task.wait(0.6)
    rootPart.CFrame = startCFrame
end

return Skill
