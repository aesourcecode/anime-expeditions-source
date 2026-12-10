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
    DelayBeforeAttack = 1.72,
    DelayBetweenTicks = 0,
    Ticks = 1,

    DelayAfterAttack = 0.5,
    AttackSpeed = 1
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
    task.wait(0.3)
    local aura = timeManager:CastVFX(Meshes.Aura, UnitRootPartCFrame)
    VFXMaid:AddVFX(aura)
    timeManager:Toggle(aura, true)

    -- Lunge
    task.wait(1.07 - 0.3)
    timeManager:Toggle(aura, false)
    local Lunge = timeManager:CastVFX(Meshes.Lunge, UnitRootPartCFrame)
    VFXMaid:AddVFX(Lunge)

    -- Hit
    task.wait(0.1)
    UnitRootPart.CFrame = CFrame.new(TargetRootPartCFrame.Position + Vector3.new(0, 2, 0))
        * CFrame.Angles(UnitRootPartCFrame:ToOrientation())

    local Teleport = timeManager:CastVFX(Meshes.Teleport, TargetRootPartCFrame)
    VFXMaid:AddVFX(Teleport)

    local Hit = timeManager:CastVFX(Meshes.Hit, TargetRootPartCFrame * CFrame.new(0, 2, 1.5))
    VFXMaid:AddVFX(Hit)

    -- Slam
    task.wait(1.72 - (1.07 + 0.1))
    local Slam = timeManager:CastVFX(Meshes.Slam, TargetRootPartCFrame * CFrame.new(0, 1.5, 1.5))
    VFXMaid:AddVFX(Slam)

    -- Return
    task.wait(2.17 - 1.72)
    local Teleport = timeManager:CastVFX(Meshes.Teleport, UnitRootPartCFrame)
    VFXMaid:AddVFX(Teleport)
    UnitRootPart.CFrame = UnitRootPartCFrame
end

return Skill
