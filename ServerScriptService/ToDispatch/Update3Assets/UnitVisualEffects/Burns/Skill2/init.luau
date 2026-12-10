-- Burns 2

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
    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local playingSound = timeManager:PlaySound(rt, sound, true)
        VFXMaid:Add(playingSound)
    end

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

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill2, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    VFXMaid:Add(Timeline.Play(timeManager, {

        {
            Time = 0.300,
            action = function()
                local charge = VFXCreationForBasicStuff(Meshes.Charge, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(charge)
            end
        },

        {
            Time = 2.217,
            action = function()
                local stomp = VFXCreationForBasicStuff(Meshes.Stomp, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(stomp)
            end
        },

        {
            Time = 3.967,
            action = function()
                local arm = VFXCreationForBasicStuff(Meshes.Arm, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(arm)
            end
        }
    }))
    task.wait(3.967)
end

return Skill
