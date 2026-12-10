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

    local Model = Meshes.atk2:FindFirstChild("Model"):Clone()
    Model.Parent = EffectsFolder
    VFXMaid:AddVFX(Model)
    timeManager:Emit(Model)

    local atk = Meshes.atk2:FindFirstChild("atk"):Clone()
    atk.Parent = EffectsFolder
    atk.part.CFrame = UnitRootPartCFrame * CFrame.new(0, 0, 0)
    VFXMaid:AddVFX(atk)
    timeManager:Emit(atk)

    task.wait(0.4)
    local tp = Meshes.atk2:FindFirstChild("tp1"):Clone()
    tp.Parent = EffectsFolder
    tp.part.CFrame = UnitRootPartCFrame * CFrame.new(0, 0, 0)
    VFXMaid:AddVFX(tp, 5)
    timeManager:Emit(tp)

    local mag = (UnitRootPartCFrame.Position - TargetRootPartCFrame.Position).Magnitude * 0.8
    local dir = (UnitRootPartCFrame.Position - TargetRootPartCFrame.Position).Unit * Vector3.new(1, 0, 1)
    local tweenCFrame = UnitRootPartCFrame + (dir * -mag)

    local tween = TweenService:Create(
        UnitRootPart,
        TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0),
        { CFrame = tweenCFrame }
    )
    VFXMaid:AddVFX(tween)
    tween:Play()

    task.wait(0.31)
    Model.root.CFrame = tweenCFrame * CFrame.new(0, 0, 0)

    task.wait(0.05)
    local ata = timeManager:CastVFX(Meshes.atk2.ata, tweenCFrame)
    VFXMaid:AddVFX(ata)

    task.wait(0.4)
    local ata = timeManager:CastVFX(Meshes.atk2.ata, tweenCFrame)
    VFXMaid:AddVFX(ata)

    task.wait(0.9)
    local tp1 = Meshes.atk2:FindFirstChild("tp1"):Clone()
    tp1.Parent = EffectsFolder
    tp1.part.CFrame = tweenCFrame * CFrame.new(0, 0, 0)
    VFXMaid:AddVFX(tp1, 5)
    timeManager:Emit(tp1)
    tp1.part.CFrame = CFrame.new(tp1.part.Position, UnitRootPartCFrame.Position)

    task.wait(0.1)
    UnitRootPart.CFrame = UnitRootPartCFrame
end

return Skill
