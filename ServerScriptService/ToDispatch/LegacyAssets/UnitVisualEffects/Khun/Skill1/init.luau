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
        timeManager:TrackParticles(Part)
        VFXMaid:Add(Part)
        return Part
    end

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local soundInstance = Sounds:FindFirstChildOfClass("Sound")
    if soundInstance then
        local sound = timeManager:PlaySound(unit.PrimaryPart, soundInstance, true)
        VFXMaid:GiveTasks(sound)
    end

    task.wait(0.7)
    local MainFX = VFXCreationForBasicStuff(Meshes.AtKhunVFX, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(MainFX)

    task.wait(0.1)
    local ChocolateBar = VFXCreationForBasicStuff(
        Meshes.ChocolateBar,
        RT:GetPivot() * CFrame.Angles(math.rad(-90), math.rad(-0), math.rad(0)) + Vector3.new(0, 0.5, 0)
    )

    local moveTween =
        TweenService:Create(ChocolateBar, TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
            CFrame = UnitRootPartCFrame * CFrame.Angles(math.rad(-90), math.rad(-0), math.rad(0))
                + (UnitRootPartCFrame.LookVector * 25)
        })
    VFXMaid:Add(moveTween)
    moveTween:Play()

    task.wait(0.25)
    timeManager:ToggleParticles(ChocolateBar, false)

    local fadeTween =
        TweenService:Create(ChocolateBar, TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
            Transparency = 1
        })
    VFXMaid:Add(fadeTween)
    fadeTween:Play()

    task.wait(0.8)
end

return Skill
