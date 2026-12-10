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
        timeManager:TrackParticles(Part)
        VFXMaid:Add(Part)
        return Part
    end

    -- timeManager:SetSpeed(4)

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local soundInstance = Sounds:FindFirstChildOfClass("Sound")
    if soundInstance then
        local sound = timeManager:PlaySound(unit.PrimaryPart, soundInstance, true)
        VFXMaid:GiveTasks(sound)
    end

    task.wait(0.1)
    local FlashStep = VFXCreationForBasicStuff(Meshes.FlashStep, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(FlashStep)

    task.wait(0.15)

    RT.CFrame = CFrame.lookAt(TargetRootPartCFrame.Position, TargetRootPartCFrame.Position + SavedDirection)
        + (RT.CFrame.LookVector * -2)

    local FlashStep = VFXCreationForBasicStuff(Meshes.FlashStep, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(FlashStep)

    task.wait(0.65)

    local Impact = VFXCreationForBasicStuff(Meshes.Impact, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Impact)

    task.wait(1.2)

    TweenService:Create(RT, TweenInfo.new(0.8, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
        CFrame = RT.CFrame + Vector3.new(0, 7, 0)
    }):Play()
    local zjump = VFXCreationForBasicStuff(Meshes.Jump, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(zjump)

    task.wait(1)
    local Read = VFXCreationForBasicStuff(Meshes.FlyAccelerate, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Read)

    TweenService:Create(RT, TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
        CFrame = RT.CFrame + Vector3.new(0, -7, 0)
    }):Play()

    task.wait(0.25)
    local AAAAAA = VFXCreationForBasicStuff(Meshes.VegetaMove1ReWork, RT:GetPivot() + Vector3.new(0, -1, 0))
    timeManager:GetParticles():AbsoluteEmit(AAAAAA)

    task.wait(0.5)

    local FlashStep = VFXCreationForBasicStuff(Meshes.FlashStep, RT:GetPivot())

    timeManager:GetParticles():AbsoluteEmit(FlashStep)

    task.wait(0.15)

    RT.CFrame = startpos

    local FlashStep = VFXCreationForBasicStuff(Meshes.FlashStep, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(FlashStep)
end

return Skill
