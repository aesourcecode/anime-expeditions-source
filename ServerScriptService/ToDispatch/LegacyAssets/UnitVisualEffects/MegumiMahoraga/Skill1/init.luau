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
    local TweenService = timeManager.TweenService
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame
    local TargetPosition = TargetRootPartCFrame.Position
    local VFXMaid = params.VFXMaid

    local replica = params.Replica or {}
    local replicaData = replica.Data or {}
    local isShiny = replicaData.UnitData and replicaData.UnitData.Shiny
    local Animations = isShiny and Animations.Shiny or Animations.Base

    local function VFXCreationForBasicStuff(TheFX, CFrameset)
        local Part = TheFX:Clone()
        Part:PivotTo(CFrameset)
        Part.Parent = EffectsFolder
        VFXMaid:AddVFX(Part)
        return Part
    end

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill3, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local sound = timeManager:PlaySound(unit.PrimaryPart, Sounds:FindFirstChildOfClass("Sound"), true)
    VFXMaid:GiveTasks(sound)

    if isShiny then
        timeManager:AdjustAnimationTrack(animationTrack, 0.8)
    end

    task.wait(0.5)

    local AtRagaVFX = VFXCreationForBasicStuff(Meshes.AtRaga, UnitRootPartCFrame + Vector3.new(0, -2, 0))
    timeManager:GetMeshEmitterV2():AbsoluteEmit(AtRagaVFX.Raga)

    task.wait(0.6)
    AtRagaVFX.Send:PivotTo(UnitRootPartCFrame + Vector3.new(0, -1, 0))
    timeManager:GetMeshEmitterV2():AbsoluteEmit(AtRagaVFX.Send)

    local Slash = VFXCreationForBasicStuff(
        Meshes.Slash,
        (UnitRootPartCFrame + UnitRootPartCFrame.LookVector * 3)
            * CFrame.Angles(math.rad(-15), math.rad(0), math.rad(-25))
    )
    TweenService:Create(Slash.Slash, TweenInfo.new(0.1, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
        CFrame = TargetRootPartCFrame * CFrame.Angles(math.rad(-15), math.rad(0), math.rad(-25)) + Vector3.new(0, 3, 0)
    }):Play()
    TweenService:Create(Slash.SmokePart, TweenInfo.new(0.1, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
        CFrame = TargetRootPartCFrame * CFrame.Angles(math.rad(36), math.rad(-46), math.rad(-6)) + Vector3.new(0, 3, 0)
    }):Play()
    timeManager:GetMeshEmitterV2():AbsoluteEmit(Slash)

    task.wait(0.1)
    local Impact = VFXCreationForBasicStuff(Meshes.Impact, TargetRootPartCFrame + Vector3.new(0, 3, 0))
    timeManager:GetMeshEmitterV2():AbsoluteEmit(Impact.Meshes)
    timeManager:Emit(Impact)
end

return Skill
