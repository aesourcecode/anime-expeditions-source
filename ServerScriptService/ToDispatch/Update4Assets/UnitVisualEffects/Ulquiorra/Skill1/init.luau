local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local GROUND_OFFSET = Vector3.new(0, -1.5, 0)

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local targetCFrame = params.TargetCFrame
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart

    SkillVFXUtils:PlaySound(params, sounds, rootPart)

    -- His spear lives on his model, not welded in here: it needs RightHandle to animate,
    -- and that handle is sensitive. Hidden on the model (Transparency 1) and shown for
    -- the skill only, hiding again if the skill is cut short
    local spear = unit:FindFirstChild("RightHandle"):FindFirstChild("Plane")
    spear.Transparency = 0
    vfxMaid:Add(function()
        spear.Transparency = 1
    end)

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false))

    task.wait(0.7)
    SkillVFXUtils:Emit(params, meshes.Start, rootPart:GetPivot())

    task.wait(2.3)
    SkillVFXUtils:Emit(params, meshes.Stab, rootPart:GetPivot() + GROUND_OFFSET)

    task.wait(0.4)
    SkillVFXUtils:Emit(params, meshes.Explosion, targetCFrame + GROUND_OFFSET)
    spear.Transparency = 1
end

return Skill
