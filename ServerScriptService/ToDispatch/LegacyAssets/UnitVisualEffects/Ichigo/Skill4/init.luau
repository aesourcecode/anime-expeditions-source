local RunService = game:GetService("RunService")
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
    local TweenService = timeManager.TweenService

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    -- Start
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    local animationTrack = timeManager:PlayAnimation(
        unit,
        Animations:FindFirstChildOfClass("Animation"),
        Enum.AnimationPriority.Action3,
        false
    )
    VFXMaid:GiveTasks(sound, animationTrack)

    local atk4 = Meshes.atk4.Model:Clone()
    atk4.part.CFrame = UnitRootPartCFrame
    atk4.Parent = EffectsFolder
    VFXMaid:AddVFX(atk4, 6)
    timeManager:Emit(atk4)

    local tp = Meshes.atk4.tp:Clone()
    tp.Part.CFrame = UnitRootPartCFrame
    tp.Parent = EffectsFolder
    VFXMaid:AddVFX(tp, 6)
    timeManager:Emit(tp)

    task.wait(0.7)
    for i, v in pairs(atk4.beams.beamred.beamsblack.beam1:GetChildren()) do
        if v:IsA("Beam") then
            local Transparencyshoottween = TweenService:Create(
                v,
                TweenInfo.new(rand(0.1, 0.2), Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0),
                { Width0 = 15, Width1 = 0 }
            ):Play()
        end
    end
    for i, v in pairs(atk4.beams.beamred.beamsblack.beam:GetChildren()) do
        if v:IsA("Beam") then
            local Transparencyshoottween = TweenService:Create(
                v,
                TweenInfo.new(rand(0.1, 0.2), Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0),
                { Width0 = 4, Width1 = 0 }
            ):Play()
        end
    end

    task.wait(0.575)
    local emit = Meshes.atk4.emit:Clone()
    emit:PivotTo(UnitRootPartCFrame)
    emit.Parent = EffectsFolder
    VFXMaid:AddVFX(emit, 6)
    timeManager:Emit(emit)

    for i, v in pairs(atk4.beams.beamred.beamsblack.beam1:GetChildren()) do
        if v:IsA("Beam") then
            local Transparencyshoottween = TweenService:Create(
                v,
                TweenInfo.new(rand(0.1, 0.2), Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0),
                { Width0 = 0, Width1 = 0 }
            ):Play()
        end
    end
    for i, v in pairs(atk4.beams.beamred.beamsblack.beam:GetChildren()) do
        if v:IsA("Beam") then
            local Transparencyshoottween = TweenService:Create(
                v,
                TweenInfo.new(rand(0.1, 0.2), Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0),
                { Width0 = 0, Width1 = 0 }
            ):Play()
        end
    end

    local beam = Meshes.atk4.beam:Clone()
    beam:PivotTo(UnitRootPartCFrame)
    beam.Parent = EffectsFolder
    VFXMaid:AddVFX(beam, 6)
    timeManager:Emit(beam)

    local thread = task.spawn(function()
        local maxSize = 1.4
        local duration = 0.1
        local elapsed = 0
        local MIN_SCALE = 0.001

        while elapsed < duration do
            local alpha = elapsed / duration
            local smoothScale = (alpha ^ 0.1) * maxSize

            beam:ScaleTo(math.max(smoothScale, MIN_SCALE))

            elapsed += RunService.Heartbeat:Wait() * timeManager.Speed
        end

        beam:ScaleTo(maxSize)
    end)
    VFXMaid:AddVFX(thread)

    task.wait(0.5)
    for i, v in pairs(beam.Model:GetChildren()) do
        if v:IsA("Beam") then
            local Transparencyshoottween = TweenService:Create(
                v,
                TweenInfo.new(rand(0.4, 0.8), Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0),
                { Width0 = 0, Width1 = 0 }
            ):Play()
        end
    end

    task.wait(0.8)
end

return Skill
