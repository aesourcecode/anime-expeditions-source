local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local UnitUtils = require(Shared:WaitForChild("UnitUtils"))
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
    local AttackPosition = TargetPosition + Vector3.new(0, UnitUtils:GetUnitBoundingBoxSize(unit.Name, unit).Y / 2, 0)
    local VFXMaid = params.VFXMaid

    local RT = unit.HumanoidRootPart
    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local playingSound = timeManager:PlaySound(RT, sound, true)
        VFXMaid:Add(playingSound)
    end
    local SavedDirection = RT.CFrame.LookVector

    local startpos = unit:GetPivot()

    local extraoffset = 0.35

    local function VFXCreationForBasicStuff(TheFX, CFrameset, Parent)
        local Part = TheFX:Clone()
        Part:PivotTo(CFrameset + Vector3.new(0, extraoffset, 0))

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

    task.wait(0.25)

    local Readyh = VFXCreationForBasicStuff(Meshes.Readyh, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Readyh)
    task.wait(0.25)
    local Dash = VFXCreationForBasicStuff(Meshes.Dash, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Dash)

    TweenService:Create(RT, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
        CFrame = CFrame.lookAt(AttackPosition, AttackPosition + SavedDirection) + (RT.CFrame.LookVector * -1)
    }):Play()
    timeManager:AdjustSpeed(animationTrack, 1.35)
    task.wait(0.33)
    timeManager:AdjustSpeed(animationTrack, 1)

    local SpeedLinesBeforePunch = VFXCreationForBasicStuff(Meshes.SpeedLinesBeforePunch, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(SpeedLinesBeforePunch)
    task.wait(0.1)
    local Impact = VFXCreationForBasicStuff(Meshes.Impact, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Impact)

    task.wait(0.9)

    unit:PivotTo(startpos)
end

return Skill
