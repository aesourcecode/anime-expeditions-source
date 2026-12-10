local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local SOUND_DELAY = 0.5
local SPEAR_THROW_TIME = 0.25
local SPEAR_ROTATION = CFrame.Angles(math.rad(-115), math.rad(-180), math.rad(-180))

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local targetCFrame = params.TargetCFrame
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart

    vfxMaid:Add(task.delay(SOUND_DELAY, function()
        SkillVFXUtils:PlaySound(params, sounds, rootPart)
    end))

    -- His spear lives on his model, not welded in here: it needs RightHandle to animate,
    -- and that handle is sensitive. Hidden on the model (Transparency 1) and shown for
    -- the skill only, hiding again if the skill is cut short
    local spear = unit:WaitForChild("RightHandle"):WaitForChild("Plane")
    spear.Transparency = 0
    vfxMaid:Add(function()
        spear.Transparency = 1
    end)

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false))

    task.wait(0.7)
    SkillVFXUtils:Emit(params, meshes.Start, rootPart:GetPivot())

    task.wait(2.1)
    SkillVFXUtils:Emit(params, meshes.THROW, rootPart:GetPivot())

    -- The held spear hides and a copy flies to the target
    local spearRotation = targetCFrame.Rotation * SPEAR_ROTATION
    local fakeSpear =
        SkillVFXUtils:Spawn(params, meshes.FakeSpear, CFrame.new(spear:GetPivot().Position) * spearRotation)
    SkillVFXUtils:Tween(params, fakeSpear, SPEAR_THROW_TIME, {
        CFrame = CFrame.new(targetCFrame.Position - Vector3.yAxis) * spearRotation
    }, Enum.EasingStyle.Linear, Enum.EasingDirection.In)
    spear.Transparency = 1

    task.wait(SPEAR_THROW_TIME)
    fakeSpear:Destroy()
    SkillVFXUtils:Emit(params, meshes.Explosion, targetCFrame + Vector3.new(0, -1.5, 0))
end

return Skill
