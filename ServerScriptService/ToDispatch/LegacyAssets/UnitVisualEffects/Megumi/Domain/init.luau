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

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    timeManager:AdjustAnimationTrack(animationTrack, 0.7)
    VFXMaid:GiveTasks(animationTrack)

    local sound = timeManager:PlaySound(unit.PrimaryPart, Sounds:FindFirstChildOfClass("Sound"), true)
    VFXMaid:GiveTasks(sound)

    local swamp = Meshes.Model:Clone()
    swamp.Parent = EffectsFolder
    swamp:PivotTo(UnitRootPartCFrame)
    timeManager:ToggleParticles(swamp, true, 1)
    VFXMaid:Add(swamp)

    timeManager:wait(1)
    timeManager:ToggleParticles(swamp, false)

    timeManager:wait(0.5)
end

return Skill
