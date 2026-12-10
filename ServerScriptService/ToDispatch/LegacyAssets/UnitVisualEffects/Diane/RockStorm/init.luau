local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Types = require(Shared:WaitForChild("Types"))

-- Skill
local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local UnitRootPart = unit.PrimaryPart
    local TweenInfo = timeManager.TweenInfo
    local TweenService = timeManager.TweenService
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame
    local TargetPosition = TargetRootPartCFrame.Position
    local VFXMaid = params.VFXMaid

    local function VFXCreationForBasicStuff(TheFX, CFrameset)
        local Part = TheFX:Clone()
        Part:PivotTo(CFrameset)
        Part.Parent = EffectsFolder
        VFXMaid:AddVFX(Part)
        return Part
    end

    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"), true)
    VFXMaid:Add(sound)

    task.wait(0.15)
    local Fragement = VFXCreationForBasicStuff(Meshes.Fragment, UnitRootPartCFrame + Vector3.new(0, 2, 0))
    timeManager:Emit(Fragement)
    TweenService:Create(Fragement, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, 0, false, 0), {
        CFrame = Fragement.CFrame * CFrame.new(0, 1.5, 0) * CFrame.Angles(math.rad(0), math.rad(-90), math.rad(-25)),
        Size = Vector3.new(2.296, 2.026, 1.608)
    }):Play()

    task.wait(0.3)
    TweenService:Create(Fragement, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In, 0, false, 0), {
        CFrame = (TargetRootPartCFrame * CFrame.Angles(math.rad(0), math.rad(-90), math.rad(-25)))
            + Vector3.new(0, -1.5, 0)
    }):Play()

    task.wait(0.3)
    local Impact = VFXCreationForBasicStuff(Meshes.FragmentExplosion, TargetRootPartCFrame + Vector3.new(0, 2, 0))
    timeManager:GetMeshEmitterV2():AbsoluteEmit(Impact)
    timeManager:Toggle(Fragement, false)
    Fragement.Transparency = 1
end

return Skill
