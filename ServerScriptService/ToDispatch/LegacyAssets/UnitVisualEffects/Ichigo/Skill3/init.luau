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

    local function VFXCreationForBasicStuff(TheFX, CFrameset)
        local Part = TheFX:Clone()
        Part:PivotTo(CFrameset)
        Part.Parent = EffectsFolder
        VFXMaid:AddVFX(Part)
        return Part
    end

    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill3, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(sound, animationTrack)

    task.wait(1)
    local DashFX = VFXCreationForBasicStuff(Meshes.Dash, UnitRootPartCFrame)
    timeManager:Emit(DashFX)

    local distance = (UnitRootPartCFrame.Position - TargetRootPartCFrame.Position).Magnitude - 3
    UnitRootPart.CFrame = UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * (distance * 0.3))

    task.wait(0.25)
    UnitRootPart.CFrame = UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * (distance * 0.6))

    task.wait(0.15)
    UnitRootPart.CFrame = UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * (distance * 0.8))

    local info = TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
    local goal = UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * (distance * 0.9))
    local tween = TweenService:Create(UnitRootPart, info, { CFrame = goal })
    VFXMaid:Add(tween)
    tween:Play()

    task.wait(0.35)
    local Impact = VFXCreationForBasicStuff(
        Meshes.emit,
        UnitRootPart.CFrame + (UnitRootPartCFrame.LookVector * 7) + Vector3.new(0, -0.5, 0)
    )
    timeManager:Emit(Impact)

    task.wait(0.75)
    UnitRootPart.CFrame = UnitRootPartCFrame
    task.wait(0.3)
end

return Skill
