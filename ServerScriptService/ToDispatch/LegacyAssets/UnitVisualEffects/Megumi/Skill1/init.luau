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

    local RT = unit.HumanoidRootPart
    local SavedDirection = RT.CFrame.LookVector

    local function VFXCreationForBasicStuff(TheFX, CFrameset, Parent)
        local Part = TheFX:Clone()
        Part:PivotTo(CFrameset)

        if Parent then
            Part.Parent = Parent
        else
            Part.Parent = EffectsFolder
        end
        VFXMaid:Add(Part)
        return Part
    end

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local sound = timeManager:PlaySound(unit.PrimaryPart, Sounds:FindFirstChildOfClass("Sound"), true)
    VFXMaid:GiveTasks(sound)
    task.wait(0.55)

    local StartFX = VFXCreationForBasicStuff(Meshes.Start, UnitRootPartCFrame)
    timeManager:Emit(StartFX)
    timeManager:GetMeshEmitter():AbsoluteEmit(StartFX.Mesh)
    task.wait(0.55)

    local magnitude = (UnitRootPartCFrame.Position - TargetRootPartCFrame.Position).Magnitude * 0.8
    local pivotPosition = UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * magnitude)
    TweenService:Create(RT, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
        CFrame = pivotPosition
    }):Play()
    task.wait(1.4)

    local Slashes = VFXCreationForBasicStuff(Meshes.Slashes, RT.CFrame)
    timeManager:GetMeshEmitter():AbsoluteEmit(Slashes.First)
    task.wait(0.45)
    timeManager:GetMeshEmitter():AbsoluteEmit(Slashes.Second)

    task.wait(0.65)
    timeManager:GetMeshEmitter():AbsoluteEmit(Slashes.Last)
    timeManager:GetMeshEmitter():AbsoluteEmit(Slashes.Last.MAin.BeamSlash.sIDEbEAMS)
end

return Skill
