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
    DelayBeforeAttack = 0.25 + 0.3 + 0.26,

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
    local TweenService = timeManager.TweenService

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame
    local SavedDirection = UnitRootPartCFrame.LookVector

    local VFXMaid = params.VFXMaid
    local sound = timeManager:PlaySound(UnitRootPart, Sounds.atk1)
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Attack1, Enum.AnimationPriority.Action3, false)
    VFXMaid:AddVFX(sound)
    VFXMaid:AddVFX(animationTrack)
    weldRika(unit, false)

    task.wait(0.25)
    local Dash = Meshes.YutaDash:Clone()
    Dash.Parent = EffectsFolder
    Dash.CFrame = UnitRootPartCFrame * CFrame.new(0, 0, -3)
    timeManager:Emit(Dash)
    timeManager:Toggle(unit.FX.YutaDashFX, true, nil, true)
    VFXMaid:AddVFX(Dash)

    local info = TweenInfo.new(0.75, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
    local direction = (TargetRootPartCFrame.Position - UnitRootPartCFrame.Position).Unit
    direction *= Vector3.new(1, 0, 1)

    local magnitude = (TargetRootPartCFrame.Position - UnitRootPartCFrame.Position).Magnitude * 0.8
    local goalCFrame = UnitRootPartCFrame + (direction * magnitude)
    local tween = TweenService:Create(UnitRootPart, info, { CFrame = goalCFrame })
    tween:Play()
    VFXMaid:AddVFX(tween)

    task.wait(0.3)
    timeManager:Toggle(unit.FX.YutaDashFX, false, nil, true)

    task.wait(0.26)
    local Slash = Meshes.YutaSlash:Clone()
    Slash.Parent = EffectsFolder
    Slash.CFrame = goalCFrame
    Slash.SideSmoke.CFrame = goalCFrame + (UnitRootPartCFrame.RightVector * 4.5)
    timeManager:Emit(Slash)
    VFXMaid:AddVFX(Slash)

    task.wait(0.8)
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
