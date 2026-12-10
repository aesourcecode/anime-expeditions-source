-- Crocodile sand line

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
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame
    local TargetPosition = TargetRootPartCFrame.Position
    local VFXMaid = params.VFXMaid
    local rt = unit:WaitForChild("HumanoidRootPart")
    local startingPosition = rt.CFrame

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

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill2, Enum.AnimationPriority.Action, false)
    VFXMaid:GiveTasks(animationTrack)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(rt, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    local eventsThread = {
        {
            Time = 0.350,
            action = function()
                local step = VFXCreationForBasicStuff(Meshes.Stepback, UnitRootPartCFrame)
                timeManager:GetParticles():AbsoluteEmit(step)
            end
        },

        {
            Time = 1.25,
            action = function()
                local offsetTween =
                    TweenService:Create(rt, TweenInfo.new(0.05, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
                        CFrame = rt.CFrame * CFrame.new(0, -0.35, 0)
                    })
                VFXMaid:Add(offsetTween)
                offsetTween:Play()
            end
        },

        {
            Time = 1.3,
            action = function()
                local part1 = VFXCreationForBasicStuff(
                    Meshes.Part1,
                    rt.CFrame + (rt.CFrame.LookVector * -0.75) + Vector3.new(0, 0.3, 0)
                )
                timeManager:GetParticles():AbsoluteEmit(part1)
            end
        },

        {
            Time = 1.883,
            action = function()
                local part2 = VFXCreationForBasicStuff(Meshes.Part2, rt.CFrame + (rt.CFrame.LookVector * -1))
                local returnTween =
                    TweenService:Create(rt, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
                        CFrame = startingPosition
                    })
                VFXMaid:Add(returnTween)

                timeManager:GetParticles():AbsoluteEmit(part2)
                returnTween:Play()
            end
        }
    }
    local previousTime = 0

    local thread = task.spawn(function()
        for _, event in ipairs(eventsThread) do
            task.wait(event.Time - previousTime)
            previousTime = event.Time

            event.action()
        end
    end)
    VFXMaid:Add(thread)
    task.wait(1.883)
end

return Skill

-- 0.350, 1.3, 1.883
