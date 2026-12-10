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
    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local playingSound = timeManager:PlaySound(RT, sound, true)
        VFXMaid:Add(playingSound)
    end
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
        timeManager:TrackParticles(Part)
        VFXMaid:Add(Part)
        return Part
    end
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    task.wait(0.8)

    local Whirlpooool = VFXCreationForBasicStuff(Meshes.Whirlpooool, TargetRootPartCFrame + Vector3.new(0, -1, 0))
    timeManager:GetParticles():AbsoluteEmit(Whirlpooool)
    task.wait(0.6)
    local BigPool = VFXCreationForBasicStuff(Meshes.BigPool, TargetRootPartCFrame + Vector3.new(0, -1, 0))
    timeManager:GetParticles():AbsoluteEmit(BigPool)
end

return Skill
