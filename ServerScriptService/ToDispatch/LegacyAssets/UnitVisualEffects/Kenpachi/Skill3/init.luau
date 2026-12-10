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

    local Model = Meshes.atk3:FindFirstChild("Model"):Clone()
    Model.Parent = EffectsFolder
    Model.part.CFrame = UnitRootPartCFrame * CFrame.new(0, 0, 0)
    VFXMaid:AddVFX(Model)
    timeManager:Emit(Model)

    task.wait(0.75)
    TweenService:Create(Model.part.PointLight, TweenInfo.new(0.2), { Range = 24 }):Play()

    local thread = task.spawn(function()
        local trail1 = Meshes.atk3.Trail1:Clone()
        trail1.Parent = EffectsFolder
        trail1.Position = UnitRootPartCFrame.Position + Vector3.new(0, -2, 0)
        VFXMaid:AddVFX(trail1)

        TweenService:Create(trail1, TweenInfo.new(0.4), { Position = trail1.Position + Vector3.new(0, 6, 0) }):Play()
        TweenService:Create(trail1, TweenInfo.new(0.4), { Orientation = Vector3.new(0, 355, 0) }):Play()

        task.wait(0.4)
        timeManager:Toggle(trail1, false)
    end)
    VFXMaid:AddVFX(thread)

    task.wait(1)
    TweenService:Create(Model.part.PointLight, TweenInfo.new(0.2), { Range = 0 }):Play()

    task.wait(0.2)
end

return Skill
