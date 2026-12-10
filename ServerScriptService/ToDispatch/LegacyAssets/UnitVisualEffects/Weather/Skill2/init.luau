-- Weather Report 2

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
    local stand = unit:WaitForChild("Stand")

    local standrt = stand:WaitForChild("HumanoidRootPart")
    local standStartPoint = standrt.CFrame

    local magnitude = (UnitRootPartCFrame.Position - TargetRootPartCFrame.Position).Magnitude * 0.80
    local pivotPosition = UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * magnitude)
    local standWeld = stand:FindFirstChildOfClass("Weld")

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

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill2User, Enum.AnimationPriority.Action, false)
    local animationTrack2 =
        timeManager:PlayAnimation(stand, Animations.Skill2Stand, Enum.AnimationPriority.Action, false)
    VFXMaid:GiveTasks(animationTrack)
    VFXMaid:GiveTasks(animationTrack2)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound and standrt then
        local soundTrack = timeManager:PlaySound(standrt, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    VFXMaid:Add(Timeline.Play(timeManager, {

        {
            Time = 0.567,
            action = function()
                local RD = VFXCreationForBasicStuff(Meshes.RD, rt.CFrame + Vector3.new(0, -1, 0))
                timeManager:GetParticles():AbsoluteEmit(RD)
            end
        },

        {
            Time = 1.567,
            action = function()
                local standTween = timeManager.TweenService:Create(
                    standrt,
                    TweenInfo.new(0.4, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut),
                    { CFrame = pivotPosition }
                )
                standTween:Play()
                VFXMaid:Add(standTween)
            end
        },

        {
            Time = 2.117,
            action = function()
                local impact = VFXCreationForBasicStuff(Meshes.BoomBoom, standrt.CFrame + Vector3.new(0, 1, 0))
                timeManager:GetParticles():AbsoluteEmit(impact)
            end
        },

        {
            Time = 3.5,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, standrt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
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
            Time = 3.56,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, standrt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp) -- this position isnt correct I think its due to the end position I dm'd you about
            end
        }
    }))
    task.wait(3.56)
    unlock()
end

return Skill
