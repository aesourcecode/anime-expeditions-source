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

Skill.Information = {
    DelayBeforeAttack = 0.45 + 0.05 + 0.2 + 0.25 + 0.25,

    DelayBetweenTicks = 0,
    Ticks = 1,

    DelayAfterAttack = 1
}

local function weldRika(unit: Model, state: boolean)
    local rika = unit:FindFirstChild("Rika")
    if not rika or not rika.Parent then
        return
    end
    rika.RootPart.Anchored = not state
    rika.RootPart.Weld.Enabled = state
end

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = params.TimeManager.task
    local TweenInfo = params.TimeManager.TweenInfo

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector
    local sound = timeManager:PlaySound(UnitRootPart, Sounds.atk2)
    local aniamtionTrack = timeManager:PlayAnimation(unit, Animations.Attack2, Enum.AnimationPriority.Action3, false)
    VFXMaid:AddVFX(sound)
    VFXMaid:AddVFX(aniamtionTrack)

    weldRika(unit, false)

    task.wait(0.45)
    timeManager:Emit(unit.FX.BlackFlashFX.Emit)
    timeManager:Toggle(unit.FX.BlackFlashFX, true, nil, true)
    timeManager:Toggle(unit.FX.BlackFlashFX.Emit, false, nil, true)

    task.wait(0.05)
    local direction = (TargetRootPartCFrame.Position - UnitRootPartCFrame.Position).Unit
    direction *= Vector3.new(1, 0, 1)

    local magnitude = (TargetRootPartCFrame.Position - UnitRootPartCFrame.Position).Magnitude * 0.8
    local goalCFrame = UnitRootPartCFrame + (direction * magnitude)
    UnitRootPart.CFrame = goalCFrame
    timeManager:Emit(unit.FX.BlackFlashFX.Emit)

    task.wait(0.2)
    timeManager:Toggle(unit["Right Arm"], true, nil, true)

    task.wait(0.25)
    local EnableFX = Meshes.BlackFlashImpactENalbe:Clone()
    EnableFX.Parent = EffectsFolder
    EnableFX.CFrame = unit["Right Arm"].CFrame + (UnitRootPartCFrame.LookVector * 1.5)
    timeManager:Toggle(EnableFX, true, nil, true)
    VFXMaid:AddVFX(EnableFX)

    task.wait(0.25)
    timeManager:Toggle(EnableFX, false, nil, true)
    timeManager:Toggle(unit["Right Arm"], false, nil, true)

    local Impactoo = Meshes.BlackFlashImpact:Clone()
    Impactoo.Parent = EffectsFolder
    Impactoo.CFrame = goalCFrame - Vector3.new(0, -0.5, 0)
    timeManager:Emit(Impactoo)
    VFXMaid:AddVFX(Impactoo)

    timeManager:Emit(unit.FX.BlackFlashFX.Emit)
    timeManager:Toggle(unit.FX.BlackFlashFX, false, nil, true)

    task.wait(0.35)
    local Tp = Meshes.YutaTP:Clone()
    Tp.Parent = EffectsFolder
    Tp.Position = UnitRootPartCFrame.Position
    timeManager:Emit(Tp)
    VFXMaid:AddVFX(Tp)

    task.wait(0.05)
    UnitRootPart.CFrame = UnitRootPartCFrame

    task.wait(0.05)
    local Tp = Meshes.YutaTP:Clone()
    Tp.Parent = EffectsFolder
    Tp.Position = UnitRootPartCFrame.Position
    timeManager:Emit(Tp)
    VFXMaid:AddVFX(Tp)
    weldRika(unit, true)
end

return Skill
