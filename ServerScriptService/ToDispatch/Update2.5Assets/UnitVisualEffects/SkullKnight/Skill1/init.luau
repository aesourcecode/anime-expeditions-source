-- SkullKnight 1

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Modules = script:WaitForChild("Modules")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Types = require(Shared:WaitForChild("Types")) -- if or when you move the thing up just offset the anything spawning at rt.CFrame by as much and should all be good
local Timeline = require(Modules.Timeline)

-- Tunables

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
    local horse = unit:WaitForChild("Horse")
    local rt = unit:WaitForChild("HumanoidRootPart")
    local startPoint = rt.CFrame

    local magnitude = (UnitRootPartCFrame.Position - TargetRootPartCFrame.Position).Magnitude * 0.850
    local pivotPosition = UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * magnitude)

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

    local lift = Vector3.new(0, 0, 0)
    local liftunit = Vector3.new(0, 1, 0)

    local originalmotor = horse.Motor6D
    local originalmotorc0 = originalmotor.C0
    originalmotor.C0 = originalmotor.C0 + Vector3.new(0, -0.75, 0)

    local animationTrack1 =
        timeManager:PlayAnimation(unit, Animations.RiderSkill1, Enum.AnimationPriority.Action3, false)
    local animationTrack2 =
        timeManager:PlayAnimation(horse, Animations.HorseSkill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack1, animationTrack2)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local sound = timeManager:PlaySound(rt, sound, true)
        VFXMaid:Add(sound)
    end

    VFXMaid:Add(Timeline.Play(timeManager, {
        {
            Time = 0.0,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
                unit:PivotTo(pivotPosition + liftunit)
            end
        },

        {
            Time = 0.0 + 0.06,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame - lift)
                timeManager:GetParticles():AbsoluteEmit(tp)
            end
        },

        {
            Time = 0.533,
            action = function()
                local slash1 = VFXCreationForBasicStuff(Meshes.Slash1, rt.CFrame - lift)
                timeManager:GetParticles():AbsoluteEmit(slash1)
            end
        },

        {
            Time = 0.967,
            action = function()
                local slash2 = VFXCreationForBasicStuff(Meshes.Slash2, rt.CFrame - lift)
                timeManager:GetParticles():AbsoluteEmit(slash2)
            end
        },

        {
            Time = 1.650,
            action = function()
                local slash1 = VFXCreationForBasicStuff(Meshes.Slash1, rt.CFrame - lift)
                timeManager:GetParticles():AbsoluteEmit(slash1)
            end
        },

        {
            Time = 2.417,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame - lift)
                timeManager:GetParticles():AbsoluteEmit(tp)
                unit:PivotTo(startPoint)
            end
        },

        {
            Time = 2.417 + 0.06,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
                originalmotor.C0 = originalmotorc0
                animationTrack1:Stop()
                animationTrack2:Stop()
            end
        }
    }))
    task.wait(2.417 + 0.06 + 0.5)
end

return Skill
