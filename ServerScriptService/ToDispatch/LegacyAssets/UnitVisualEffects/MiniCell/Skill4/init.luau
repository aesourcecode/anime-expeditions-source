-- Cell kamehameha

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

    local function VFXCreationForBasicStuff(TheFX, CFrameset, Parent)
        local Part = TheFX:Clone()
        Part:PivotTo(CFrameset)

        if Parent then
            Part.Parent = Parent
        else
            Part.Parent = EffectsFolder
        end
        timeManager:TrackParticles(Part)
        VFXMaid:Add(Part)
        return Part
    end

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill4, Enum.AnimationPriority.Action, false)
    VFXMaid:GiveTasks(animationTrack)

    local soundInstance = Sounds:FindFirstChildOfClass("Sound")
    if soundInstance then
        local sound = timeManager:PlaySound(unit.PrimaryPart, soundInstance, true)
        VFXMaid:GiveTasks(sound)
    end

    local RT = unit:WaitForChild("HumanoidRootPart")
    local lArm = unit:WaitForChild("Left Arm")
    local returnPoint = RT.CFrame
    local ballOffset = CFrame.new(1.199, -0.638, 1)

    local Tp1 = VFXCreationForBasicStuff(Meshes.Tp, UnitRootPartCFrame)

    timeManager:GetParticles():AbsoluteEmit(Tp1)

    local riseTween = TweenService:Create(RT, TweenInfo.new(0.05, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
        CFrame = CFrame.lookAt(
            (RT.CFrame + Vector3.new(0, 7, 0)).Position + (RT.CFrame.LookVector * 6),
            TargetRootPartCFrame.Position
        )
    })
    VFXMaid:Add(riseTween)
    riseTween:Play()

    task.wait(0.05)
    local Tp2 = VFXCreationForBasicStuff(Meshes.Tp, RT.CFrame)

    timeManager:GetParticles():AbsoluteEmit(Tp2)

    task.wait(0.583)

    local currentPos = RT.CFrame
    local ball = VFXCreationForBasicStuff(Meshes.formingBall, currentPos * ballOffset)

    local weld1 = Instance.new("WeldConstraint")
    weld1.Part0 = lArm
    weld1.Part1 = ball:WaitForChild("ArmWeld")
    weld1.Parent = ball:WaitForChild("ArmWeld")

    timeManager:GetParticles():AbsoluteEmit(ball)

    task.wait(1.337)

    local currentPos = RT.CFrame
    local beamStart = RT.Position
    local impactCF = TargetRootPartCFrame * CFrame.new(0, -1.5, 0)
    local impactPos = impactCF.Position
    local beamCF = CFrame.lookAt(beamStart, impactPos)

    local beam = VFXCreationForBasicStuff(Meshes.kame, beamCF)
    timeManager:GetParticles():AbsoluteEmit(beam)

    local impact = VFXCreationForBasicStuff(Meshes.Impact, impactCF)
    timeManager:GetParticles():AbsoluteEmit(impact)

    task.wait(2.316)

    local currentPos = RT.CFrame
    local Tp3 = VFXCreationForBasicStuff(Meshes.Tp, RT.CFrame)
    timeManager:GetParticles():AbsoluteEmit(Tp3)

    task.wait(0.05)

    local returnTween = TweenService:Create(RT, TweenInfo.new(0.05, Enum.EasingStyle.Quart), { CFrame = returnPoint })
    VFXMaid:Add(returnTween)
    returnTween:Play()

    local landing = VFXCreationForBasicStuff(Meshes.Landing, UnitRootPartCFrame)

    timeManager:GetParticles():AbsoluteEmit(Tp1)
    timeManager:GetParticles():AbsoluteEmit(landing)

    task.wait(0.55)
end

return Skill

-- 0.633, 1.917,
