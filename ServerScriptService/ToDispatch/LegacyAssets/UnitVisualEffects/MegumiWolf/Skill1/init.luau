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

    local function VFXCreationForBasicStuff(TheFX, CFrameset)
        local Part = TheFX:Clone()
        Part:PivotTo(CFrameset)
        Part.Parent = EffectsFolder
        VFXMaid:AddVFX(Part)
        return Part
    end

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill2, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local _sound = timeManager:PlaySound(unit.PrimaryPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:GiveTasks(animationTrack)
    task.wait(0.2)

    local magnitude = (UnitRootPartCFrame.Position - TargetRootPartCFrame.Position).Magnitude * 0.8
    local pivotPosition = UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * magnitude)
    TweenService:Create(RT, TweenInfo.new(1.7, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
        CFrame = pivotPosition
    }):Play()

    task.wait(0.4)
    local AllFX = VFXCreationForBasicStuff(Meshes.DogFX, RT.CFrame)
    timeManager:Emit(AllFX.FootStep)

    task.wait(0.2)
    AllFX:PivotTo(RT.CFrame)
    timeManager:Emit(AllFX.FootStep2)

    task.wait(0.7)
    AllFX:PivotTo(RT.CFrame)

    timeManager:GetMeshEmitterV2():AbsoluteEmit(AllFX.Slash)
    task.wait(1)
    RT.CFrame = UnitRootPartCFrame
    task.wait(0.5)
end

return Skill
