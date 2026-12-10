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

    local UnitStats = params.UnitStats or {}
    local Range = UnitStats.Range or 20

    -- Start
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Attack2, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(sound, animationTrack)

    task.wait(0.65)
    local atd = Meshes.Attack2.AtDiane:Clone()
    atd.Parent = EffectsFolder
    atd:PivotTo(UnitRootPartCFrame + Vector3.new(0, -1.25, 0))
    timeManager:Emit(atd)
    VFXMaid:AddVFX(atd)
    timeManager:GetMeshEmitter():AbsoluteEmit(atd.UpTrial)

    task.wait(0.6)
    local Impactmax = Meshes.Attack2.Rising:Clone()
    Impactmax.Parent = EffectsFolder
    Impactmax:PivotTo(TargetRootPartCFrame + Vector3.new(0, -1.3, 0))
    timeManager:Emit(Impactmax)
    VFXMaid:AddVFX(Impactmax)

    timeManager:GetMeshEmitter():AbsoluteEmit(Impactmax.Risingmetoer.UpTrial)
    timeManager:GetMeshEmitter():AbsoluteEmit(Impactmax.Risingmetoer.UpTrial2)
    timeManager:GetMeshEmitter():AbsoluteEmit(Impactmax.Risingmetoer.Beams)

    local raer = Meshes.Attack2.ATpl:Clone()
    raer.Parent = EffectsFolder
    raer:PivotTo(UnitRootPartCFrame)
    timeManager:Emit(raer)
    VFXMaid:AddVFX(raer)

    task.wait(0.2)
end

return Skill
