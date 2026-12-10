-- Weather report 3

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
    local _rt = unit:WaitForChild("HumanoidRootPart")

    local stand = unit:WaitForChild("Stand")
    local standrt = stand:WaitForChild("HumanoidRootPart")
    local standStartPoint = standrt.CFrame

    local magnitude = (UnitRootPartCFrame.Position - TargetRootPartCFrame.Position).Magnitude * 0.95
    local pivotPosition = UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * magnitude)
    local standWeld = stand:FindFirstChildOfClass("Weld")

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

    local function lock()
        if not unit.Parent then
            return
        end
        if not standWeld or not standrt then
            return
        end
        standWeld.Enabled = false
        standrt.Anchored = true
    end
    lock()

    local function unlock()
        if not unit.Parent then
            return
        end
        if not standWeld or not standrt then
            return
        end
        standrt.Anchored = false
        standWeld.Enabled = true
    end
    VFXMaid:Add(unlock)

    local animationTrack = timeManager:PlayAnimation(stand, Animations.Skill3, Enum.AnimationPriority.Action, false)
    VFXMaid:GiveTasks(animationTrack)

    VFXMaid:Add(Timeline.Play(timeManager, {

        {
            Time = 0.333,
            action = function()
                local standTween = timeManager.TweenService:Create(
                    standrt,
                    TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut),
                    { CFrame = pivotPosition }
                )
                standTween:Play()
                VFXMaid:Add(standTween)
            end
        },

        {
            Time = 0.417,
            action = function()
                local pre = VFXCreationForBasicStuff(Meshes.Buildup, standrt.CFrame)
                local weld1 = Instance.new("WeldConstraint")
                weld1.Part0 = pre.Buildup
                weld1.Part1 = stand.Torso
                weld1.Parent = pre.Buildup
                timeManager:GetParticles():AbsoluteEmit(pre)
            end
        },

        {
            Time = 0.683,
            action = function()
                local air = VFXCreationForBasicStuff(Meshes["JaneYou'reearlymeshes"], standrt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(air)
            end
        },

        {
            Time = 0.867,
            action = function()
                local start = VFXCreationForBasicStuff(Meshes.Rainboom, standrt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(start)
            end
        },

        {
            Time = 1.483,
            action = function()
                local impact = VFXCreationForBasicStuff(Meshes.BoomBoom, standrt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(impact)
            end
        },

        {
            Time = 2.65,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, standrt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
            end
        },

        {
            Time = 2.717,
            action = function()
                local standTween = timeManager.TweenService:Create(
                    standrt,
                    TweenInfo.new(0.05, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                    { CFrame = standStartPoint }
                )
                standTween:Play()
                VFXMaid:Add(standTween)
            end
        },

        {
            Time = 2.777,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, standStartPoint)
                timeManager:GetParticles():AbsoluteEmit(tp)
            end
        }
    }))

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound and standrt then
        local soundTrack = timeManager:PlaySound(standrt, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    task.wait(2.777)
    unlock()
end

return Skill
