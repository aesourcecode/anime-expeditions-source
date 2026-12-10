local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local effectsfolder = workspace.CurrentCamera

-- Custom modules/functions
local Types = require(Shared:WaitForChild("Types"))

-- Skill
local Skill = {}

local function rand(min, max)
    return math.random() * (max - min) + min
end

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local TweenInfo = timeManager.TweenInfo

    local rt = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    -- Start
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill4, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local function VFXCreationForBasicStuff(TheFX, CFrameset, Parent)
        local Part = TheFX:Clone()
        Part:PivotTo(CFrameset)

        if Parent then
            Part.Parent = Parent
        else
            Part.Parent = effectsfolder
        end
        timeManager:TrackParticles(Part)
        VFXMaid:Add(Part)
        return Part
    end

    task.wait(0.7)
    local sound = timeManager:PlaySound(rt, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:GiveTasks(sound)

    task.wait(0.9)
    local MainFX = VFXCreationForBasicStuff(Meshes.FX, rt.CFrame)
    timeManager:GetParticles():AbsoluteEmit(MainFX)

    task.wait(3.6)
end

return Skill
