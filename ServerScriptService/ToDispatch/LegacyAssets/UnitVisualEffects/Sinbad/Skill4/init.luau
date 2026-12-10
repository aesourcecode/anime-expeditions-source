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
    timeManager:AdjustAnimationTrack(animationTrack, 2.15)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(RT, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    local ChargeR = VFXCreationForBasicStuff(Meshes.ChargeR, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(ChargeR)

    task.wait(0.35)
    local beam = VFXCreationForBasicStuff(Meshes.beam, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(beam)

    task.wait(1.25)
    local Explode = VFXCreationForBasicStuff(Meshes.Explode, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Explode)
end

return Skill
