local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Types = require(Shared:WaitForChild("Types"))

-- Skill
local Skill = {}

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

    local animationTrack = timeManager:PlayAnimation(
        unit,
        Animations:FindFirstChildOfClass("Animation"),
        Enum.AnimationPriority.Action3,
        false
    )
    VFXMaid:GiveTasks(animationTrack)

    task.wait(0.45)

    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:GiveTasks(sound)

    task.wait(0.65)

    -- Shoot
    local shoot = timeManager:CastVFX(Meshes.Shoot, UnitRootPartCFrame * CFrame.new(0, 0, -1))
    VFXMaid:AddVFX(shoot)

    -- Projectile
    local projectile = Meshes.Projectile:Clone()
    projectile.Parent = EffectsFolder
    projectile.CFrame = UnitRootPartCFrame
        + (UnitRootPartCFrame.LookVector * 1.6)
        + (UnitRootPartCFrame.RightVector * -0.5)
        + Vector3.new(0, 0.25, 0)
    timeManager:Toggle(projectile, true)
    VFXMaid:AddVFX(projectile)

    local TweenComplete =
        TweenService:Create(projectile, TweenInfo.new(0.35, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), {
            Position = TargetRootPartCFrame.Position
        })
    TweenComplete:Play()
    VFXMaid:AddVFX(TweenComplete)

    task.wait(0.35)
    timeManager:Toggle(projectile, false)

    -- Explode
    local explosion = timeManager:CastVFX(Meshes.Explode, TargetRootPartCFrame)
    VFXMaid:AddVFX(explosion)
end

return Skill
