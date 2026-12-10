local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")

-- Custom modules/functions
local Types = require(Shared:WaitForChild("Types"))

-- Skill
local Skill = {}

Skill.Information = {
    DelayBeforeAttack = 1.95,
    DelayBetweenTicks = 0,
    Ticks = 1,

    DelayAfterAttack = 0.5,
    AttackSpeed = 1.5
}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local TweenInfo = timeManager.TweenInfo

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    -- Start
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:GiveTasks(sound)

    local animationTrack = timeManager:PlayAnimation(
        unit,
        Animations:FindFirstChildOfClass("Animation"),
        Enum.AnimationPriority.Action3,
        false
    )
    VFXMaid:GiveTasks(animationTrack)

    -- Aura
    task.wait(0.38)
    local aura = timeManager:CastVFX(Meshes.Aura, UnitRootPartCFrame)
    VFXMaid:AddVFX(aura)
    timeManager:Toggle(aura, true)

    -- Slash
    task.wait(1.95 - 0.38)
    timeManager:Toggle(aura, false)
    local slash = timeManager:CastVFX(Meshes.Slash, UnitRootPartCFrame)
    VFXMaid:AddVFX(slash)
end

return Skill
