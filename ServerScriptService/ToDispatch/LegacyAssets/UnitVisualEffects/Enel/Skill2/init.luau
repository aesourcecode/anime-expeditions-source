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

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill2, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)
    task.wait(1.0)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(RT, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    task.wait(0.9)
    for i = 1, 4, 1 do
        local LineDash12 = VFXCreationForBasicStuff(
            Meshes.LineDash12,
            (RT:GetPivot() + Vector3.new(math.random(-7, 7), -1.35, math.random(-7, 7)))
                * CFrame.Angles(math.rad(math.random(-15, 15)), 0, math.rad(math.random(-25, 25)))
        )
        timeManager:GetParticles():AbsoluteEmit(LineDash12)
        task.wait(0.1)
    end

    local Tpup = VFXCreationForBasicStuff(Meshes.E, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Tpup)

    task.wait(0.15)
    local Thr = VFXCreationForBasicStuff(Meshes.Thr, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Thr)

    task.wait(0.15)
    local Impact = VFXCreationForBasicStuff(Meshes.Impact, TargetRootPartCFrame + Vector3.new(0, -1.5, 0))
    timeManager:GetParticles():AbsoluteEmit(Impact)
end

return Skill
