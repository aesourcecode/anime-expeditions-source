-- Burns 1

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
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame
    local TargetPosition = TargetRootPartCFrame.Position
    local VFXMaid = params.VFXMaid
    local rt = unit:WaitForChild("HumanoidRootPart")
    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local playingSound = timeManager:PlaySound(rt, sound, true)
        VFXMaid:Add(playingSound)
    end
    local startPoint = unit:GetPivot()

    local magnitude = (UnitRootPartCFrame.Position - TargetRootPartCFrame.Position).Magnitude * 0.6
    local pivotPosition = UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * magnitude)

    local magnitude2 = (UnitRootPartCFrame.Position - TargetRootPartCFrame.Position).Magnitude * 0.95
    local pivotPosition2 = UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * magnitude2)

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

    VFXMaid:Add(Timeline.Play(timeManager, {

        {
            Time = 0.000,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
                unit:PivotTo(pivotPosition)
            end
        },

        {
            Time = 0.000 + 0.06,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
            end
        },

        {
            Time = 0.333,
            action = function()
                local barrage = VFXCreationForBasicStuff(Meshes.Barrage, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(barrage)
            end
        },

        {
            Time = 1.200,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
                unit:PivotTo(pivotPosition2)
            end
        },

        {
            Time = 1.200 + 0.06,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
            end
        },

        {
            Time = 1.700,
            action = function()
                local slam = VFXCreationForBasicStuff(Meshes.EndImpact, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(slam)
            end
        },

        {
            Time = 3.750,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
                unit:PivotTo(startPoint)
            end
        },

        {
            Time = 3.750 + 0.06,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
            end
        }
    }))
    task.wait(3.750 + 0.06)
end

return Skill
