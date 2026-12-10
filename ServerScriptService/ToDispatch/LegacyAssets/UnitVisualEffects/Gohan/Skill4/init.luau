-- gohan transformation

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
    local _rt = unit:WaitForChild("HumanoidRootPart")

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

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill4, Enum.AnimationPriority.Action, false)
    VFXMaid:GiveTasks(animationTrack)

    local soundInstance = Sounds:FindFirstChildOfClass("Sound")
    if soundInstance then
        local sound = timeManager:PlaySound(unit.PrimaryPart, soundInstance, true)
        VFXMaid:GiveTasks(sound)
    end

    VFXMaid:Add(Timeline.Play(timeManager, {

        {
            Time = 0.00,
            action = function()
                local start = VFXCreationForBasicStuff(Meshes.Start, UnitRootPartCFrame)
                timeManager:GetParticles():AbsoluteEmit(start)
            end
        },

        {
            Time = 0.833,
            action = function()
                local middle = VFXCreationForBasicStuff(Meshes.Middle, UnitRootPartCFrame)
                timeManager:GetParticles():AbsoluteEmit(middle)
            end
        },

        {
            Time = 2.317,
            action = function()
                local ending = VFXCreationForBasicStuff(Meshes.End, UnitRootPartCFrame)
                timeManager:GetParticles():AbsoluteEmit(ending)
            end
        }
    }))

    task.wait(4.3)
end

return Skill
