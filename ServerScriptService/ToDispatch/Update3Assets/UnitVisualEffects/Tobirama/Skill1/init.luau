local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Utils = require(Shared:WaitForChild("Utils"))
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
    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local playingSound = timeManager:PlaySound(RT, sound, true)
        VFXMaid:Add(playingSound)
    end
    local SavedDirection = RT.CFrame.LookVector

    local startpos = unit:GetPivot()

    local function VFXCreationForBasicStuff(TheFX, CFrameset, Parent)
        local Part = TheFX:Clone()
        Part:PivotTo(CFrameset)

        if Parent then
            Part.Parent = Parent
        else
            Part.Parent = EffectsFolder
        end
        timeManager:TrackParticles(Part)
        VFXMaid:Add(Part)
        return Part
    end

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    task.wait(1.1)

    local Kunai = VFXCreationForBasicStuff(Meshes.Kunai, RT:GetPivot() + (RT.CFrame.LookVector * 1))
    TweenService:Create(Kunai, TweenInfo.new(0.25, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0), {
        CFrame = CFrame.lookAt(TargetRootPartCFrame.Position, TargetRootPartCFrame.Position + SavedDirection)
            + (RT.CFrame.LookVector * -3)
    }):Play()

    task.wait(0.25)
    local TP = VFXCreationForBasicStuff(
        Meshes.TP,
        CFrame.lookAt(TargetRootPartCFrame.Position, TargetRootPartCFrame.Position + SavedDirection)
            + (RT.CFrame.LookVector * -3)
    )
    timeManager:GetParticles():AbsoluteEmit(TP)
    task.wait(0.05)

    local distance = Utils:GetMagnitude(UnitRootPartCFrame, TargetRootPartCFrame, true)
    local offset = UnitRootPartCFrame.LookVector * (distance * 0.8)
    RT.CFrame = UnitRootPartCFrame + offset

    TP.CFrame = RT:GetPivot()
    timeManager:GetParticles():AbsoluteEmit(TP)
    Kunai:Destroy()

    task.wait(0.5)

    local Punch = VFXCreationForBasicStuff(Meshes.Punch, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Punch)

    task.wait(0.7)
    local TP = VFXCreationForBasicStuff(Meshes.TP, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(TP)
    task.wait(0.05)
    unit:PivotTo(startpos)
    TP.CFrame = RT:GetPivot()
    timeManager:GetParticles():AbsoluteEmit(TP)
end

return Skill
