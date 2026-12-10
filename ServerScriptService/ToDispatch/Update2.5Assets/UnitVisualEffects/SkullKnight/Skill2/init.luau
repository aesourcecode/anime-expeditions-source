-- SkullKnight 2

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
    local TweenService = timeManager.TweenService
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame
    local TargetPosition = TargetRootPartCFrame.Position
    local VFXMaid = params.VFXMaid
    local rt = unit:WaitForChild("HumanoidRootPart")
    local horse = unit:WaitForChild("Horse")
    local startPoint = rt.CFrame

    local magnitude = (UnitRootPartCFrame.Position - TargetRootPartCFrame.Position).Magnitude * 0.99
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
        timeManager:PlayAnimation(unit, Animations.RiderSkill2, Enum.AnimationPriority.Action3, false)
    local animationTrack2 =
        timeManager:PlayAnimation(horse, Animations.HorseSkill2, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack1, animationTrack2)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local sound = timeManager:PlaySound(rt, sound, true)
        VFXMaid:Add(sound)
    end

    local lift = Vector3.new(0, 0, 0)
    local liftunit = Vector3.new(0, 1, 0)

    local originalmotor = horse.Motor6D
    local originalmotorc0 = originalmotor.C0
    originalmotor.C0 = originalmotor.C0 + Vector3.new(0, -0.75, 0)

    VFXMaid:Add(Timeline.Play(timeManager, {
        {
            Time = 0,
            action = function()
                local driver = Instance.new("CFrameValue")
                driver.Value = rt.CFrame + lift
                VFXMaid:Add(driver)
                VFXMaid:GiveTasks(driver.Changed:Connect(function(cf)
                    unit:PivotTo(cf)
                end))

                unit:PivotTo(driver.Value)
                local tween = TweenService:Create(
                    driver,
                    TweenInfo.new(1.95, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
                    { Value = pivotPosition + liftunit }
                )
                VFXMaid:Add(tween)
                tween:Play()
            end
        },

        {
            Time = 0.133,
            action = function()
                local back = VFXCreationForBasicStuff(Meshes.back, rt.CFrame - lift)
                timeManager:GetParticles():AbsoluteEmit(back)
            end
        },

        {
            Time = 0.183,
            action = function()
                local front = VFXCreationForBasicStuff(Meshes.front, rt.CFrame - lift)
                timeManager:GetParticles():AbsoluteEmit(front)
            end
        },

        {
            Time = 0.533,
            action = function()
                local front = VFXCreationForBasicStuff(Meshes.front, rt.CFrame - lift)
                timeManager:GetParticles():AbsoluteEmit(front)
            end
        },

        {
            Time = 0.633,
            action = function()
                local back = VFXCreationForBasicStuff(Meshes.back, rt.CFrame - lift)
                timeManager:GetParticles():AbsoluteEmit(back)
            end
        },

        {
            Time = 0.733,
            action = function()
                local front = VFXCreationForBasicStuff(Meshes.front, rt.CFrame - lift)
                timeManager:GetParticles():AbsoluteEmit(front)
            end
        },

        {
            Time = 1.000,
            action = function()
                local front = VFXCreationForBasicStuff(Meshes.front, rt.CFrame - lift)
                timeManager:GetParticles():AbsoluteEmit(front)
            end
        },

        {
            Time = 1.133,
            action = function()
                local back = VFXCreationForBasicStuff(Meshes.back, rt.CFrame - lift)
                timeManager:GetParticles():AbsoluteEmit(back)
            end
        },

        {
            Time = 1.233,
            action = function()
                local front = VFXCreationForBasicStuff(Meshes.front, rt.CFrame - lift)
                timeManager:GetParticles():AbsoluteEmit(front)
            end
        },

        {
            Time = 1.533,
            action = function()
                local back = VFXCreationForBasicStuff(Meshes.back, rt.CFrame - lift)
                timeManager:GetParticles():AbsoluteEmit(back)
            end
        },

        {
            Time = 2.033,
            action = function()
                local stomp = VFXCreationForBasicStuff(Meshes.Stomp, rt.CFrame - lift)
                timeManager:GetParticles():AbsoluteEmit(stomp)
            end
        },

        {
            Time = 2.617,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame - lift)
                timeManager:GetParticles():AbsoluteEmit(tp)
                unit:PivotTo(startPoint)
            end
        },

        {
            Time = 2.617 + 0.06,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
                originalmotor.C0 = originalmotorc0
                animationTrack1:Stop()
                animationTrack2:Stop()
            end
        }
    }))
    task.wait(2.617 + 0.06 + 0.5)
end

return Skill
