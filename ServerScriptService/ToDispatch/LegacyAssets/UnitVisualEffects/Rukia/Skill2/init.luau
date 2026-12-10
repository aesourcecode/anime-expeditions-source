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

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    -- Start
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:GiveTasks(sound)

    local animationTrack = timeManager:PlayAnimation(
        unit,
        Animations:FindFirstChildOfClass("Animation"),
        Enum.AnimationPriority.Action3,
        false
    )
    VFXMaid:GiveTasks(animationTrack)

    local Model = Meshes.atk2:FindFirstChild("Model"):Clone()
    Model.Parent = EffectsFolder
    Model.part.CFrame = UnitRootPartCFrame * CFrame.new(0, 0, 0)
    VFXMaid:AddVFX(Model, 5)
    timeManager:Emit(Model)
    task.wait(0.6)

    TweenService:Create(
        UnitRootPart,
        TweenInfo.new(0.1, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0),
        {
            CFrame = CFrame.new(TargetRootPartCFrame.Position) * CFrame.Angles(UnitRootPartCFrame:ToEulerAnglesXYZ())
        }
    ):Play()
    task.wait(0.2)

    local slash = Meshes.atk2:FindFirstChild("slash"):Clone()
    slash.Parent = EffectsFolder
    slash.root.CFrame = TargetRootPartCFrame
    VFXMaid:AddVFX(slash, 5)
    timeManager:Emit(slash)

    task.wait(0.2)
    local exp = Meshes.atk2:FindFirstChild("exp"):Clone()
    exp.Parent = EffectsFolder
    exp.root.CFrame = TargetRootPartCFrame
    VFXMaid:AddVFX(exp, 5)
    timeManager:Emit(exp)

    local ice = Meshes.atk2.ice:Clone()
    ice.root.CFrame = exp.root.CFrame * CFrame.new(0, -0.6, 0)
    ice.Parent = EffectsFolder
    VFXMaid:AddVFX(ice, 5)

    local atk = Meshes.atk2:FindFirstChild("atk"):Clone()
    atk.Parent = EffectsFolder
    atk.part.CFrame = TargetRootPartCFrame
    VFXMaid:AddVFX(atk, 5)
    timeManager:Emit(atk)

    local Transparencyshoottween = TweenService:Create(
        ice.root.PointLight,
        TweenInfo.new(0.15, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out, 0, false, 0),
        { Range = 20 }
    ):Play()

    task.wait(0.9)
    UnitRootPart.CFrame = UnitRootPartCFrame

    task.wait(0.5)
    local Transparencyshoottween = TweenService:Create(
        ice.root.PointLight,
        TweenInfo.new(0.35, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out, 0, false, 0),
        { Range = 0 }
    ):Play()
    for i, v in pairs(ice.a.root:GetChildren()) do
        if v:IsA("Beam") then
            local Transparencyshoottween = TweenService:Create(
                v,
                TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0),
                { Width0 = 0, Width1 = 0 }
            ):Play()
        end
    end

    for i, v in pairs(ice.b.root:GetChildren()) do
        if v:IsA("Beam") then
            local Transparencyshoottween = TweenService:Create(
                v,
                TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0),
                { Width0 = 0, Width1 = 0 }
            ):Play()
        end
    end

    for i, v in pairs(ice.c.root:GetChildren()) do
        if v:IsA("Beam") then
            local Transparencyshoottween = TweenService:Create(
                v,
                TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0),
                { Width0 = 0, Width1 = 0 }
            ):Play()
        end
    end

    timeManager:ToggleParticles(ice, false)
    local Transparencyshoottween = TweenService:Create(
        ice.a.b,
        TweenInfo.new(0.15, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out, 0, false, 0),
        { Transparency = 1 }
    ):Play()
    local Transparencyshoottween = TweenService:Create(
        ice.b.b,
        TweenInfo.new(0.15, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out, 0, false, 0),
        { Transparency = 1 }
    ):Play()
    local Transparencyshoottween = TweenService:Create(
        ice.c.b,
        TweenInfo.new(0.15, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out, 0, false, 0),
        { Transparency = 1 }
    ):Play()
    task.wait(0.15)
end

return Skill
