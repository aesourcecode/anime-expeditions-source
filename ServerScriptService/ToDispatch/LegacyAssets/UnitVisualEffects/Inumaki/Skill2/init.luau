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

local function rand(min, max)
    return math.random() * (max - min) + min
end

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local TweenInfo = timeManager.TweenInfo

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    -- Start
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill3, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(sound, animationTrack)

    task.wait(0.15)

    for i, v in pairs(Meshes.ArmVFX:GetDescendants()) do
        if v:IsA("ParticleEmitter") then
            local fx = v:Clone()
            if unit["Right Arm"] then
                fx.Parent = unit["Right Arm"]
            else
                fx:Destroy()
            end
            VFXMaid:AddVFX(fx)
            timeManager:Emit(fx)
        end
    end

    task.wait(0.35)

    local Main = Meshes.BlastAwayFX:Clone()
    Main:PivotTo(UnitRootPartCFrame)
    Main.Parent = EffectsFolder
    timeManager:Emit(Main)
    VFXMaid:AddVFX(Main)

    -- extra code for emitting meshes tba
end

return Skill
