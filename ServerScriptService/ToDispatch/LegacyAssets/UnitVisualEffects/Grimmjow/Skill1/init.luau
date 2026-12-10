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
    local TweenService = timeManager.TweenService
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
        VFXMaid:AddVFX(Part)
        return Part
    end

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    local sound = timeManager:PlaySound(unit.PrimaryPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:GiveTasks(animationTrack, sound)

    local Start = VFXCreationForBasicStuff(Meshes.atk2, UnitRootPartCFrame)
    timeManager:Emit(Start)

    task.wait(0.5)
    local ArmFX = Meshes.Emit1:Clone()
    ArmFX.Parent = unit:FindFirstChild("Right Arm")
    timeManager:Emit(ArmFX)
    VFXMaid:AddVFX(ArmFX)

    task.wait(0.3)
    local ArmFX2 = Meshes.Enable1:Clone()
    ArmFX2.Parent = unit:FindFirstChild("Right Arm")
    timeManager:Emit(ArmFX2)
    VFXMaid:AddVFX(ArmFX2)

    task.wait(0.3)
    local Dash = VFXCreationForBasicStuff(Meshes.emitdash, UnitRootPartCFrame)
    timeManager:Emit(Dash)

    local Beam = VFXCreationForBasicStuff(Meshes.Beam, UnitRootPartCFrame * CFrame.new(0.171, 0.234, -1.464))
    TweenService:Create(Beam.part.SpotLight, TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), {
        Range = 18
    }):Play()

    local Scaleupth = task.spawn(function()
        local baseScale = 0.4
        local intensity = 0.2
        local duration = 0.7
        local speed = 0.005

        local startTime = timeManager.Time

        while timeManager.Time - startTime < duration do
            local randomScale = baseScale + (math.random(-100, 100) / 100) * intensity
            Beam:ScaleTo(randomScale)
            task.wait(speed)
        end

        Beam:ScaleTo(0.4)
    end)
    VFXMaid:AddVFX(Scaleupth)

    task.wait(0.75)
    TweenService:Create(Beam.part.SpotLight, TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), {
        Range = 0
    }):Play()

    for i, v in pairs(Beam.beams:GetChildren()) do
        if v:IsA("Beam") then
            local Transparencyshoottween = TweenService:Create(
                v,
                TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0),
                { Width0 = 0, Width1 = 0, CurveSize0 = 0, CurveSize1 = 0 }
            ):Play()
        end
    end

    TweenService:Create(Beam.OutlineRed, TweenInfo.new(0.3), { Size = Vector3.new(0, 0, 211.798), Transparency = 1 })
        :Play()
    TweenService:Create(Beam.OutlineBlack, TweenInfo.new(0.3), { Size = Vector3.new(0, 0, 220.089), Transparency = 1 })
        :Play()

    task.wait(0.2)
    timeManager:ToggleParticles(Beam, false)

    task.wait(1)
end

return Skill
