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
    local rika = unit:FindFirstChild("Rika") or unit

    -- Start
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    local animationTrack =
        timeManager:PlayAnimation(rika, Animations.RikaLoveBeam, Enum.AnimationPriority.Action3, false)
    local animationTrack2 =
        timeManager:PlayAnimation(unit, Animations.Attack4Yuta, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(sound, animationTrack, animationTrack2)

    task.wait(1)
    timeManager:AdjustAnimationTrack(animationTrack2, 0.5)
    local ChargeOrb = Meshes.ATK4.TrueLoveOrb:Clone()
    ChargeOrb.Parent = EffectsFolder
    ChargeOrb:PivotTo(UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * 1.5) + Vector3.new(0, 2.5, 0))
    timeManager:ToggleParticles(ChargeOrb, true)
    VFXMaid:AddVFX(ChargeOrb, 4.5)
    timeManager:GetMeshEmitter():AbsoluteEmit(ChargeOrb)

    task.wait(0.7)
    timeManager:AdjustAnimationTrack(animationTrack2, 1)
    timeManager:ToggleParticles(ChargeOrb, false)

    local Beam = Meshes.ATK4.TRUELOVEBEAMM:Clone()
    Beam.Parent = EffectsFolder
    Beam:PivotTo(UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * -4) + Vector3.new(0, 0, 0))
    timeManager:Emit(Beam)
    VFXMaid:AddVFX(Beam, 5.5)
    timeManager:GetMeshEmitter():AbsoluteEmit(Beam)

    task.wait(1)
end

return Skill
