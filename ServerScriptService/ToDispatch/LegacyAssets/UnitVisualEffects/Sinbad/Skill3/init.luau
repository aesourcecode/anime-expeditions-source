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

    local startpos = RT.CFrame
    local function VFXCreationForBasicStuff(TheFX, CFrameset, Parent)
        local Part = TheFX:Clone()
        Part:PivotTo(CFrameset)

        if Parent then
            Part.Parent = Parent
        else
            Part.Parent = EffectsFolder
        end
        for _, v in Part:GetDescendants() do
            if v:IsA("BasePart") then
                v.Anchored = true
            end
        end
        timeManager:TrackParticles(Part)
        VFXMaid:Add(Part)
        return Part
    end

    local unitAnimations = unit:FindFirstChild("Animations")
    local skillAnimation = unitAnimations and unitAnimations:FindFirstChild(script.Name)
        or Animations:FindFirstChild(script.Name)
    local animationTrack = timeManager:PlayAnimation(unit, skillAnimation, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(RT, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    task.wait(0.25)
    local IntoAir = VFXCreationForBasicStuff(Meshes.IntoAir, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(IntoAir)

    task.wait(0.1)
    local Charge = VFXCreationForBasicStuff(Meshes.Charge, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Charge)

    task.wait(1.25)
    local SinbadLightningEmit = VFXCreationForBasicStuff(Meshes.SinbadLightningEmit, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(SinbadLightningEmit)

    task.wait(0.25)
    local ImpactLightningStrike =
        VFXCreationForBasicStuff(Meshes.ImpactLightningStrike, TargetRootPartCFrame + Vector3.new(0, -1.5, 0))
    timeManager:GetParticles():AbsoluteEmit(ImpactLightningStrike)
end

return Skill
