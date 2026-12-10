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

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    local UnitStats = params.UnitStats or {}
    local Range = UnitStats.Range or 20

    -- Start
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Attack1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(sound, animationTrack)

    task.wait(0.75)
    local atd = Meshes.Attack1.AtDiane:Clone()
    atd.Parent = EffectsFolder
    atd:PivotTo(UnitRootPartCFrame + Vector3.new(0, -1.25, 0))
    timeManager:Emit(atd)
    timeManager:GetMeshEmitter():AbsoluteEmit(atd.UpTrial)
    VFXMaid:AddVFX(atd)

    task.wait(1)
    local rocksrise = Meshes.Attack1.RockRising:Clone()
    rocksrise.Parent = EffectsFolder
    rocksrise:PivotTo(UnitRootPartCFrame)
    VFXMaid:AddVFX(rocksrise)
    timeManager:Emit(rocksrise)
    TweenService:Create(rocksrise["Mesh1.0"], TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
        Transparency = 0
    }):Play()

    task.wait(1.5)
    timeManager:Emit(rocksrise)
    TweenService:Create(rocksrise["Mesh1.0"], TweenInfo.new(0.1, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
        Transparency = 1
    }):Play()
    rocksrise["Mesh1.0"].LocalTransparencyModifier = 1
    task.wait(0.2)
end

return Skill
