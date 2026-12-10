-- SkullKnight 3

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Modules = script:WaitForChild("Modules")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Types = require(Shared:WaitForChild("Types"))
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
    local rt = unit:WaitForChild("HumanoidRootPart")
    local horse = unit:WaitForChild("Horse")
    local rt = unit:WaitForChild("HumanoidRootPart")
    local startPoint = rt.CFrame

    local magnitude = (UnitRootPartCFrame.Position - TargetRootPartCFrame.Position).Magnitude * 0.65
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

    local animationTrack1 =
        timeManager:PlayAnimation(unit, Animations.RiderSkill3, Enum.AnimationPriority.Action3, false)
    local animationTrack2 =
        timeManager:PlayAnimation(horse, Animations.HorseSkill3, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack1, animationTrack2)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local sound = timeManager:PlaySound(rt, sound, true)
        VFXMaid:Add(sound)
    end

    local liftunit = Vector3.new(0, 1.5, 0)
    local originalmotor = horse.Motor6D
    local originalmotorc0 = originalmotor.C0
    originalmotor.C0 = originalmotor.C0 + Vector3.new(0, -0.75, 0)

    local lift = Vector3.new(0, 0, 0)

    rt.CFrame = rt.CFrame + liftunit

    VFXMaid:Add(Timeline.Play(timeManager, {

        {
            Time = 0.000,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
                unit:PivotTo(pivotPosition + liftunit)
            end
        },

        {
            Time = 0 + 0.06,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame - liftunit)
                timeManager:GetParticles():AbsoluteEmit(tp)
            end
        },

        {
            Time = 0.283,
            action = function()
                local slash = VFXCreationForBasicStuff(Meshes.Slash, rt.CFrame - lift)
                timeManager:GetParticles():AbsoluteEmit(slash)
            end
        },

        {
            Time = 0.667,
            action = function()
                local portal = VFXCreationForBasicStuff(Meshes.Portal, rt.CFrame - lift)
                timeManager:GetParticles():AbsoluteEmit(portal)
            end
        },

        {
            Time = 1.533,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame - lift)
                timeManager:GetParticles():AbsoluteEmit(tp)
                unit:PivotTo(startPoint)
            end
        },

        {
            Time = 1.533 + 0.06,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
                originalmotor.C0 = originalmotorc0
                animationTrack1:Stop()
                animationTrack2:Stop()
            end
        }
    }))
    task.wait(1.533 + 0.06 + 0.5)
end

return Skill
