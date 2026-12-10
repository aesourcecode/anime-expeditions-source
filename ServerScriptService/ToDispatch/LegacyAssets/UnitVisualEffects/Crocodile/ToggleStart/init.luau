-- Crocodile skill start + active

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
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame
    local TargetPosition = TargetRootPartCFrame.Position
    local VFXMaid = params.VFXMaid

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

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Start, Enum.AnimationPriority.Action3, false) -- start up animation
    VFXMaid:GiveTasks(animationTrack)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(unit.HumanoidRootPart, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    local start = VFXCreationForBasicStuff(Meshes.ModelStart, UnitRootPartCFrame)

    task.wait(0.767)
    timeManager:GetParticles():AbsoluteEmit(start)

    task.wait(0.1)
    local toggle = VFXCreationForBasicStuff(Meshes.Model, UnitRootPartCFrame)
    timeManager:GetParticles():AbsoluteEnable(toggle)

    task.wait(0.133)
    local animationTrack2 = timeManager:PlayAnimation(unit, Animations.Enable, Enum.AnimationPriority.Action2, true) -- toggled animation
    VFXMaid:GiveTasks(animationTrack2)

    task.wait(3) -- implement whatever you want to do to cause the toggle off / time ou
    animationTrack2:Stop()
    timeManager:GetParticles():AbsoluteDisable(toggle)
end

return Skill

-- skill 6 is the end animation + effects all action values are sorted
