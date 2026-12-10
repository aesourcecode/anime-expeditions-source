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

    local animationTrack =
        timeManager:PlayAnimation(unit, Animations.RelocateStart, Enum.AnimationPriority.Action2, false)
    VFXMaid:GiveTasks(animationTrack)

    if isShiny then
        timeManager:AdjustAnimationTrack(animationTrack, 1.15)
    end

    local sound = timeManager:PlaySound(unit.PrimaryPart, Sounds:FindFirstChildOfClass("Sound"), true)
    VFXMaid:GiveTasks(sound)

    task.wait(0.7)

    local JumpFX = VFXCreationForBasicStuff(Meshes.Jump, UnitRootPartCFrame + Vector3.new(0, -3.5, 0))
    timeManager:GetMeshEmitterV2():AbsoluteEmit(JumpFX)
    TweenService:Create(unit.PrimaryPart, TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
        CFrame = UnitRootPartCFrame + Vector3.new(0, 25, 0)
    }):Play()

    task.wait(0.2)
    local Zap = VFXCreationForBasicStuff(Meshes.ZapB, UnitRootPartCFrame + Vector3.new(0, -2, 0))
    timeManager:GetMeshEmitterV2():AbsoluteEmit(Zap)

    for _, descendant in ipairs(unit:GetDescendants()) do
        if descendant:IsA("MeshPart") then
            descendant.Transparency = 1
        end
    end

    task.wait(0.4)
    for _, descendant in ipairs(unit:GetDescendants()) do
        if descendant:IsA("MeshPart") then
            descendant.Transparency = 0
        end
    end
    unit.PrimaryPart.CFrame = TargetRootPartCFrame + Vector3.new(0, 5, 0)

    local animationTrack =
        timeManager:PlayAnimation(unit, Animations.RelocateEnd, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local Zap = VFXCreationForBasicStuff(Meshes.Zap, TargetRootPartCFrame + Vector3.new(0, 2, 0))
    timeManager:GetMeshEmitterV2():AbsoluteEmit(Zap)

    task.wait(0.22)
    local Landing = VFXCreationForBasicStuff(Meshes.Landing, TargetRootPartCFrame + Vector3.new(0, -1.5, 0))
    timeManager:GetMeshEmitterV2():AbsoluteEmit(Landing.Meshes)
    timeManager:Emit(Landing)
end

return Skill
