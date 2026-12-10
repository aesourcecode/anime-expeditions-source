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
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame
    local TargetPosition = TargetRootPartCFrame.Position
    local VFXMaid = params.VFXMaid

    local RT = unit.HumanoidRootPart
    local SavedDirection = RT.CFrame.LookVector
    local startpos = RT.CFrame

    local function VFXCreationForBasicStuff(TheFX, CFrameset, Parent)
        local Part = TheFX:Clone()
        Part:PivotTo(CFrameset)

        if Parent then
            Part.Parent = Parent
        else
            Part.Parent = EffectsFolder
        end
        for _, v in Part:GetDescendants() do
            if v:IsA("BasePart") then
                v.Anchored = true
            end
        end
        timeManager:TrackParticles(Part)
        VFXMaid:Add(Part)
        return Part
    end

    local weapons = unit:FindFirstChild("Weapons")
    local hand = weapons and weapons:FindFirstChild("Hand")

    local animationTrackHand =
        timeManager:PlayAnimation(hand, Animations.Skill1Hand, Enum.AnimationPriority.Action4, false)
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack, animationTrackHand)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(RT, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    task.wait(0.55)
    local Statt = VFXCreationForBasicStuff(Meshes.Shooting, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Statt)

    timeManager:AdjustAnimationTrack(animationTrack, 0.3)
    timeManager:AdjustAnimationTrack(animationTrackHand, 0.3)

    task.wait(3)
    local Statt = VFXCreationForBasicStuff(Meshes.Spin, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Statt)

    timeManager:AdjustAnimationTrack(animationTrack, 1)
    timeManager:AdjustAnimationTrack(animationTrackHand, 1)
    task.wait(1)
end

return Skill
