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

    -- Start
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    local animationTrack = timeManager:PlayAnimation(
        unit,
        Animations:FindFirstChildOfClass("Animation"),
        Enum.AnimationPriority.Action3,
        false
    )
    VFXMaid:GiveTasks(sound, animationTrack)

    local Model = Meshes.atk1:FindFirstChild("atk"):Clone()
    Model.Parent = EffectsFolder
    Model.part.CFrame = UnitRootPartCFrame
    VFXMaid:AddVFX(Model)
    timeManager:Emit(Model)

    local attack2 = Meshes.atk1:FindFirstChild("attack2"):Clone()
    attack2.Parent = EffectsFolder
    attack2.root.CFrame = UnitRootPartCFrame * CFrame.new(0, 0, 0)
    timeManager:Emit(attack2)
    VFXMaid:AddVFX(attack2)

    task.wait(0.7)
    TweenService:Create(attack2.root.PointLight, TweenInfo.new(0.2), { Range = 16 }):Play()

    task.wait(0.4)
    TweenService:Create(attack2.root.PointLight, TweenInfo.new(0.25), { Range = 0 }):Play()
end

return Skill
