-- Gohan attack 1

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

    local magnitude = (UnitRootPartCFrame.Position - TargetRootPartCFrame.Position).Magnitude * 0.85
    local pivotPosition = UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * magnitude)

    local returnPoint = rt.CFrame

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

    local soundInstance = Sounds:FindFirstChildOfClass("Sound")
    if soundInstance then
        local sound = timeManager:PlaySound(unit.PrimaryPart, soundInstance, true)
        VFXMaid:GiveTasks(sound)
    end

    VFXMaid:Add(Timeline.Play(timeManager, {

        {
            Time = 0.113,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
                local tween = timeManager.TweenService:Create(
                    rt,
                    TweenInfo.new(0.05, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                    { CFrame = pivotPosition }
                )
                tween:Play()
                VFXMaid:Add(tween)
            end
        },

        {
            Time = 0.163,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
            end
        },

        {
            Time = 0.20,
            action = function()
                local hit1 = VFXCreationForBasicStuff(Meshes.Attack1, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(hit1)
            end
        },

        {
            Time = 0.567,
            action = function()
                local hit2 = VFXCreationForBasicStuff(Meshes.Attack2, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(hit2)
            end
        },

        {
            Time = 1.067,
            action = function()
                local hit3 = VFXCreationForBasicStuff(Meshes.Attack3, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(hit3)
            end
        },

        {
            Time = 1.567,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
                local tween = timeManager.TweenService:Create(
                    rt,
                    TweenInfo.new(0.05, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                    { CFrame = returnPoint }
                )
                tween:Play()
                VFXMaid:Add(tween)
            end
        },

        {
            Time = 1.617,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
            end
        }
    }))

    task.wait(2.3)
end

return Skill
