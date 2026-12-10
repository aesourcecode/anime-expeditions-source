local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Utils = require(Shared:WaitForChild("Utils"))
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

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(RT, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    task.wait(0.2)
    local distance = Utils:GetMagnitude(UnitRootPartCFrame, TargetRootPartCFrame, true)
    local offset = UnitRootPartCFrame.LookVector * (distance * 0.8)
    RT.CFrame = UnitRootPartCFrame + offset --CFrame.lookAt(TargetRootPartCFrame.Position, TargetRootPartCFrame.Position+SavedDirection) + (RT.CFrame.LookVector * -3)

    task.wait(0.6)
    local Impact = VFXCreationForBasicStuff(Meshes.Slash, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Impact)

    task.wait(1.4)
    RT.CFrame = UnitRootPartCFrame
end

return Skill
