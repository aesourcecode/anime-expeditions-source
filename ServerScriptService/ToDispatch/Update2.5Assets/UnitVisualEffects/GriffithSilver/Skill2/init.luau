-- Griffith 2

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

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local sound = timeManager:PlaySound(rt, sound, true)
        VFXMaid:Add(sound)
    end

    VFXMaid:Add(Timeline.Play(timeManager, {

        {
            Time = 0.00,
            action = function()
                local charge = VFXCreationForBasicStuff(Meshes.Charge, rt.CFrame + Vector3.new(0, -1.5, 0))
                timeManager:GetParticles():AbsoluteEmit(charge)
            end
        },

        {
            Time = 0.933,
            action = function()
                local burst = VFXCreationForBasicStuff(Meshes.Burst, rt.CFrame + Vector3.new(0, -1.5, 0))
                timeManager:GetParticles():AbsoluteEmit(burst)
            end
        },

        {
            Time = 1.350,
            action = function()
                local line = VFXCreationForBasicStuff(Meshes.Line, rt.CFrame + Vector3.new(0, -1.5, 0))
                timeManager:GetParticles():AbsoluteEmit(line)
            end
        },

        {
            Time = 2.133,
            action = function()
                local chargeShort = VFXCreationForBasicStuff(Meshes.ChargeShort, rt.CFrame + Vector3.new(0, -1.5, 0))
                timeManager:GetParticles():AbsoluteEmit(chargeShort)
            end
        },

        {
            Time = 2.583,
            action = function()
                local burst = VFXCreationForBasicStuff(Meshes.Burst, rt.CFrame + Vector3.new(0, -1.5, 0))
                timeManager:GetParticles():AbsoluteEmit(burst)
            end
        },

        {
            Time = 2.983,
            action = function()
                local slash = VFXCreationForBasicStuff(Meshes.SlashH, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(slash)
            end
        }
    }))
    task.wait(2.983)
end

return Skill
