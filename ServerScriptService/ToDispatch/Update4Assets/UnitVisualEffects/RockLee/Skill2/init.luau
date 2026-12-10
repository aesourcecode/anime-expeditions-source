local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local Skill = {}

-- One-Man Lotus: dashes up to the enemy (however far), then snaps home. Hits match
-- SkillInfo (AssetInfo/Units/RockLee): MainSpin at 2.0s, EmitEndSpin at 3.2s, Punch at
-- 4.0s, home at 5.0s
function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart
    local startCFrame = rootPart.CFrame

    SkillVFXUtils:PlaySound(params, sounds, rootPart)
    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false))
    SkillVFXUtils:Dash(params, rootPart, SkillVFXUtils:GetLandingCFrame(params, unit, startCFrame, 4), 1.3)

    task.wait(1.5)
    SkillVFXUtils:Emit(params, meshes.Woosh, rootPart:GetPivot())

    task.wait(0.5)
    SkillVFXUtils:Emit(params, meshes.MainSpin, rootPart:GetPivot())

    task.wait(1.2)
    SkillVFXUtils:Emit(params, meshes.EmitEndSpin, rootPart:GetPivot())

    task.wait(0.8)
    SkillVFXUtils:Emit(params, meshes.Punch, rootPart:GetPivot())

    task.wait(1)
    rootPart.CFrame = startCFrame
end

return Skill
