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
    local TweenService = timeManager.TweenService

    local rt = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    local UnitStats = params.UnitStats or {}
    local Range = UnitStats.Range or 20

    -- Start
    local sound = timeManager:PlaySound(rt, Sounds:FindFirstChildOfClass("Sound"))
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill3, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(sound, animationTrack)

    local blood = Meshes.atk3:FindFirstChild("blood"):Clone()
    blood.Part.CFrame = UnitRootPartCFrame
    blood.Parent = effectsfolder
    VFXMaid:AddVFX(blood)
    timeManager:Emit(blood)
    task.wait(1)

    local beam = Meshes.atk3:FindFirstChild("beam"):Clone()
    beam.part.CFrame = UnitRootPartCFrame * CFrame.new(0, -0, -0.75)
    beam.Parent = effectsfolder
    VFXMaid:AddVFX(beam)

    local feetback = Meshes.atk3:FindFirstChild("FeetBack"):Clone()
    feetback.CFrame = UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * 3)
    feetback.Parent = effectsfolder
    VFXMaid:AddVFX(feetback)
    timeManager:Emit(feetback)

    task.wait(0.01)
    beam.end1.Anchored = true

    task.wait(0.05)
    TweenService:Create(beam.end1, TweenInfo.new(0.5), { CFrame = UnitRootPartCFrame * CFrame.new(0, 0, -Range) })
        :Play()

    task.wait(0.5)
    -- TweenService:Create(beam.end1, TweenInfo.new(1.2), {CFrame = beam.end1.CFrame *
    -- CFrame.new(0,0,-10)}):Play()

    task.wait(1.2)
    -- TweenService:Create(beam.end1, TweenInfo.new(.3), {CFrame = beam.end1.CFrame *
    -- CFrame.new(0,0,-15)}):Play()
    for i, v in pairs(beam.beam:GetChildren()) do
        if v:IsA("Beam") then
            local Transparencyshoottween = TweenService:Create(
                v,
                TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, 0, false, 0),
                { Width0 = 0, Width1 = 0 }
            ):Play()
        end
    end
    timeManager:ToggleParticles(beam, false)
    task.wait(1)
end

return Skill
