local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")

-- Custom modules/functions
local Utils = require(Shared:WaitForChild("Utils"))
local Types = require(Shared:WaitForChild("Types"))

-- Skill
local Skill = {}

Skill.Information = {
    DelayBeforeAttack = 2.87,
    DelayBetweenTicks = 0.15,
    Ticks = 3,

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

    -- Jump
    task.wait(0.52)
    local jump = Utils:CastVFX(Meshes.Jump, UnitRootPartCFrame * CFrame.new(0, 1, 0))
    VFXMaid:AddVFX(jump)

    -- L
    task.wait(1.35 - 0.52)
    local left = Utils:CastVFX(Meshes.Left, UnitRootPartCFrame)
    VFXMaid:AddVFX(left)

    -- R
    task.wait(1.53 - 1.35)
    local right = Utils:CastVFX(Meshes.Right, UnitRootPartCFrame)
    VFXMaid:AddVFX(right)

    -- L
    task.wait(1.53 - 1.53)
    local left = Utils:CastVFX(Meshes.Left, UnitRootPartCFrame)
    VFXMaid:AddVFX(left)

    -- R
    task.wait(1.92 - 1.53)
    local right = Utils:CastVFX(Meshes.Right, UnitRootPartCFrame)
    VFXMaid:AddVFX(right)

    -- L
    task.wait(2.05 - 1.92)
    local left = Utils:CastVFX(Meshes.Left, UnitRootPartCFrame)
    VFXMaid:AddVFX(left)

    -- Land
    task.wait(2.87 - 2.05)
    local land = Utils:CastVFX(Meshes.Land, UnitRootPartCFrame * CFrame.new(0, 1, 0))
    VFXMaid:AddVFX(land)

    -- Slashes
    local claws = timeManager:SpawnVFX(Meshes.Claws, TargetRootPartCFrame)
    timeManager:Toggle(claws, true)
    VFXMaid:AddVFX(claws)

    -- End
    task.wait(0.5)
    local pivotOrientation = CFrame.lookAt(UnitRootPartCFrame.Position, TargetRootPartCFrame.Position)
    local pivotCFrame = CFrame.new(TargetRootPartCFrame.Position) * CFrame.Angles(pivotOrientation:ToOrientation())
    pivotCFrame *= CFrame.Angles(0, math.rad(90), 0)

    local slashes = timeManager:CastVFX(Meshes.End, pivotCFrame)
    timeManager:Toggle(claws, false)
    VFXMaid:AddVFX(slashes)
end

return Skill
