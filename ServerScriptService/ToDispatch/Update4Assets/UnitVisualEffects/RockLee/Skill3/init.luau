local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local Skill = {}

-- Release of Pain: jumps onto the enemy, so the Boom is centered on the Circle indicator,
-- then snaps home. Hits match SkillInfo (AssetInfo/Units/RockLee): landing at 1.65s, Boom
-- at 1.75s, home at 2.75s. Bounce (1.05s) is mid-air and only visual
function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart
    local startCFrame = rootPart.CFrame

    SkillVFXUtils:PlaySound(params, sounds, rootPart)
    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false))

    task.wait(0.35)
    SkillVFXUtils:Emit(params, meshes.Jump, rootPart:GetPivot())
    SkillVFXUtils:Dash(params, rootPart, SkillVFXUtils:GetLandingCFrame(params, unit, startCFrame), 1.3)

    -- Follows him through the jump, so it's parented to the rig instead of spawned in
    -- place
    task.wait(0.4)
    SkillVFXUtils:EmitOn(params, meshes.Spin, unit:FindFirstChild("Torso") or rootPart)

    task.wait(0.3)
    SkillVFXUtils:Emit(params, meshes.Bounce, rootPart:GetPivot())

    task.wait(0.7)
    SkillVFXUtils:Emit(params, meshes.Boom, rootPart:GetPivot())

    task.wait(1)
    rootPart.CFrame = startCFrame
end

return Skill
