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

    task.wait(0.15)
    local Charge = VFXCreationForBasicStuff(Meshes.Charge, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Charge)

    task.wait(1)
    local Emits = VFXCreationForBasicStuff(Meshes.Emits, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Emits)

    task.wait(0.5)
    local Slash = VFXCreationForBasicStuff(Meshes.Slash, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Slash)

    task.wait(0.15)
    local Projectile =
        VFXCreationForBasicStuff(Meshes.Projectile, RT.CFrame + (RT.CFrame.LookVector * 2) + Vector3.new(0, -1.2, 0))
    timeManager:GetParticles():AbsoluteEnable(Projectile)
    local projectileTween = TweenService:Create(
        Projectile,
        TweenInfo.new(0.25, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0),
        { CFrame = TargetRootPartCFrame + Vector3.new(0, -1.2, 0) }
    )
    VFXMaid:Add(projectileTween)
    projectileTween:Play()

    task.wait(0.25)
    timeManager:GetParticles():AbsoluteDisable(Projectile)

    local FinalImpact = VFXCreationForBasicStuff(Meshes.FinalImpact, Projectile.CFrame)
    timeManager:GetParticles():AbsoluteEmit(FinalImpact)
end

return Skill
