-- Crocodile slash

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
    local startingPoint = rt.CFrame
    local returnTween =
        TweenService:Create(rt, TweenInfo.new(0.05, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
            CFrame = startingPoint
        })
    VFXMaid:Add(returnTween)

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

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action, false)
    VFXMaid:GiveTasks(animationTrack)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(rt, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    local magnitude = (UnitRootPartCFrame.Position - TargetRootPartCFrame.Position).Magnitude * 0.88
    local pivotPosition = UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * magnitude)

    local runTween = TweenService:Create(rt, TweenInfo.new(1.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
        CFrame = pivotPosition
    })
    VFXMaid:Add(runTween)

    local eventsThread = {
        {
            Time = 0.517,
            action = function()
                local start = VFXCreationForBasicStuff(Meshes.Runstart, rt.CFrame)
                local startBeam = VFXCreationForBasicStuff(Meshes.Beams, rt.CFrame)
                local weld1 = Instance.new("WeldConstraint")
                weld1.Part0 = rt
                weld1.Part1 = startBeam:WaitForChild("Root")
                weld1.Parent = startBeam:WaitForChild("Root")

                runTween:Play()
                timeManager:GetParticles():AbsoluteEmit(start)
                timeManager:GetParticles():AbsoluteEmit(startBeam)
            end
        },

        {
            Time = 0.717,
            action = function()
                local run1 = VFXCreationForBasicStuff(Meshes.Run1, rt.CFrame)

                timeManager:GetParticles():AbsoluteEmit(run1)
            end
        },

        {
            Time = 1.15,
            action = function()
                local run2 = VFXCreationForBasicStuff(Meshes.Run2, rt.CFrame)

                timeManager:GetParticles():AbsoluteEmit(run2)
            end
        },

        {
            Time = 1.317,
            action = function()
                local slash = VFXCreationForBasicStuff(Meshes.Slash, rt.CFrame)

                timeManager:GetParticles():AbsoluteEmit(slash)
            end
        },

        {
            Time = 2.217,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.SandTp, rt.CFrame * CFrame.new(0, -1.5, 0))
                returnTween:Play()

                timeManager:GetParticles():AbsoluteEmit(tp)
            end
        },

        {
            Time = 3.083,
            action = function()
                local clap = VFXCreationForBasicStuff(Meshes.clap, rt.CFrame)

                timeManager:GetParticles():AbsoluteEmit(clap)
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
    task.wait(3.083)
end

return Skill

-- 1.267
