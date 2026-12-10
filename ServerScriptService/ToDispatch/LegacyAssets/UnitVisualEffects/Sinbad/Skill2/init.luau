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

    local Sword = VFXCreationForBasicStuff(Meshes.Sword, RT:GetPivot() + Vector3.new(0, 7.5, 0))
    local Sword = Sword.Sword

    local animationTrack2 =
        timeManager:PlayAnimation(Sword, Animations.Skill1Swrd, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack, animationTrack2)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(RT, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    local RiseUpS = VFXCreationForBasicStuff(Meshes.RiseUpS, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(RiseUpS)

    task.wait(0.05)
    local Charge = VFXCreationForBasicStuff(Meshes.Charge, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Charge)

    task.wait(0.3)
    local BladeRiseUpEmiit = VFXCreationForBasicStuff(Meshes.BladeRiseUpEmiit, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(BladeRiseUpEmiit)

    task.wait(0.3)
    local SwordReady = VFXCreationForBasicStuff(Meshes.SwordReady, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(SwordReady)
    local SwordStab = VFXCreationForBasicStuff(Meshes.SwordStab, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(SwordStab)

    task.wait(1)
    local SwordThrust = VFXCreationForBasicStuff(Meshes.SwordThrust, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(SwordThrust)
    Sword.PrimaryPart.Transparency = 1
end

return Skill
