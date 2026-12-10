local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")

-- Directory
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Types = require(Shared:WaitForChild("Types"))

-- Skill
local Skill = {}

local function Bezier(t, p0, p1, p2)
    return (1 - t) ^ 2 * p0 + 2 * (1 - t) * t * p1 + t ^ 2 * p2
end

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = params.TimeManager.task
    local TweenInfo = params.TimeManager.TweenInfo

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame: CFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    local SavedDirection = UnitRootPart.CFrame.LookVector
    local startpos = UnitRootPart.CFrame

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Attack1, Enum.AnimationPriority.Action3, false)
    timeManager:AdjustSpeed(animationTrack, 1.25)
    VFXMaid:AddVFX(animationTrack)

    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:AddVFX(sound)

    task.wait(0.6)
    local Sjumpdash = Meshes.Jumpandash2in1combinationwow:Clone()
    Sjumpdash.Parent = EffectsFolder
    Sjumpdash.CFrame = UnitRootPartCFrame
    timeManager:Emit(Sjumpdash)
    VFXMaid:AddVFX(Sjumpdash)

    local tp = timeManager:CastVFX(Meshes.YutaTP, UnitRootPartCFrame, 0.3)
    VFXMaid:AddVFX(tp)

    local goalCFrame = CFrame.new(
        TargetRootPartCFrame.Position.X,
        UnitRootPartCFrame.Position.Y,
        TargetRootPartCFrame.Position.Z
    ) * CFrame.Angles(UnitRootPartCFrame:ToOrientation())
    UnitRootPart.CFrame = goalCFrame

    task.wait(0.25)
    local impacttt = Meshes.Luf:Clone()
    impacttt.Parent = EffectsFolder
    impacttt:PivotTo(UnitRootPartCFrame * CFrame.new(0, 0, -2))
    timeManager:Emit(impacttt)
    VFXMaid:AddVFX(impacttt)

    task.wait(0.45)
    animationTrack:Stop(0.2)
    local tp = timeManager:CastVFX(Meshes.YutaTP, UnitRootPartCFrame, 0.3)
    VFXMaid:AddVFX(tp)

    UnitRootPart.CFrame = UnitRootPartCFrame
end

return Skill
