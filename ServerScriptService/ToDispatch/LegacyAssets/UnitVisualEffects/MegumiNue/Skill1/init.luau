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

    local function VFXCreationForBasicStuff(TheFX, CFrameset)
        local Part = TheFX:Clone()
        Part:PivotTo(CFrameset)
        Part.Parent = EffectsFolder
        VFXMaid:AddVFX(Part)
        return Part
    end

    local animationTrack = timeManager:PlayAnimation(unit, Animations.SkillNue, Enum.AnimationPriority.Action4, false)
    VFXMaid:GiveTasks(animationTrack)

    local sound = timeManager:PlaySound(unit.PrimaryPart, Sounds:FindFirstChildOfClass("Sound"), true)
    VFXMaid:Add(sound)

    local NueFXAt = VFXCreationForBasicStuff(Meshes.AtNue, unit.PrimaryPart.CFrame)
    timeManager:ToggleParticles(NueFXAt.NueCharge, true)

    VFXMaid:Add(RunService.RenderStepped:Connect(function()
        NueFXAt:PivotTo(unit.PrimaryPart.CFrame)
    end))

    task.wait(0.5)
    timeManager:ToggleParticles(NueFXAt.NueCharge, false)
    timeManager:Emit(NueFXAt.ClapNue)

    task.wait(0.15)
    for i = 1, 3, 1 do
        local NueImpact = VFXCreationForBasicStuff(
            Meshes.NueStrikeImpact,
            TargetRootPartCFrame + Vector3.new(math.random(-3, 3), 0, math.random(-3, 3))
        )
        local scale = math.random(355, 755) / 1000
        NueImpact:ScaleTo(scale)
        timeManager:Emit(NueImpact)
        timeManager:GetMeshEmitterV2():AbsoluteEmit(NueImpact.Mesh)
        task.wait(0.23)
    end
end

return Skill
