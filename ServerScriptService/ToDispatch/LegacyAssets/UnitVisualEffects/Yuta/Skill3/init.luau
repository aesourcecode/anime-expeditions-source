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
    DelayBeforeAttack = 0.8 + 0.5,
    DelayBetweenTicks = 0.1,
    Ticks = 2,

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

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector
    local sound = timeManager:PlaySound(UnitRootPart, Sounds.atk3)
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Attack3, Enum.AnimationPriority.Action3, false)
    VFXMaid:AddVFX(sound)
    VFXMaid:AddVFX(animationTrack)

    -- Show Megaphone
    if unit:FindFirstChild("Megaphone") then
        unit.Megaphone.Transparency = 0
        timeManager:Emit(unit.Megaphone)
        timeManager:Toggle(unit.Megaphone, true, nil, true)

        VFXMaid:Add(task.spawn(function()
            task.wait(1.65)
            unit.Megaphone.Transparency = 1
        end))
    end

    -- Hide sword
    if unit:FindFirstChild("Cube") then
        local list = {}
        unit.Cube.Transparency = 1

        for _, part: ParticleEmitter in unit.Cube:GetDescendants() do
            if part:IsA("ParticleEmitter") and part.Enabled then
                part.Enabled = false
                table.insert(list, part)
            end
        end

        VFXMaid:Add(task.spawn(function()
            task.wait(1.65)
            unit.Cube.Transparency = 0

            if not unit or not unit.Parent then
                return
            end

            for _, part in list do
                part.Enabled = true
            end
        end))
    end

    weldRika(unit, false)

    task.wait(0.8)
    timeManager:AdjustSpeed(animationTrack, 0.35)

    local FirstImpact = Meshes.MegaphoneIN:Clone()
    FirstImpact.Parent = EffectsFolder
    FirstImpact.Position = unit.Megaphone.Position
    FirstImpact.MegaphoneIN2.Position = unit.Megaphone.Position

    timeManager:Toggle(FirstImpact.MegaphoneIN2, true, nil, true)
    VFXMaid:AddVFX(FirstImpact)

    local glass = Meshes.glass:Clone()
    glass.Parent = EffectsFolder
    glass.Position = unit.Megaphone.Position
    VFXMaid:AddVFX(glass)

    local info = TweenInfo.new(0.05, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)
    local tween = TweenService:Create(glass, info, { Size = Vector3.new(0.03, 0.03, 0.03) })
    tween:Play()
    VFXMaid:AddVFX(tween)

    task.wait(0.5)
    local info = TweenInfo.new(0.05, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)
    local tween = TweenService:Create(glass, info, { Size = Vector3.new(0.03, 0.03, 0.03) })
    tween:Play()
    timeManager:Emit(FirstImpact)
    VFXMaid:AddVFX(tween)

    task.wait(0.1)
    timeManager:Toggle(FirstImpact.MegaphoneIN2, false, nil, true)
    timeManager:AdjustSpeed(animationTrack, 1)

    local secndpimpact = Meshes.MegaphoneImpactsob:Clone()
    secndpimpact.Parent = EffectsFolder
    secndpimpact.CFrame = UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * 4) + Vector3.new(0, 0.5, 0)
    timeManager:Emit(secndpimpact)
    VFXMaid:AddVFX(secndpimpact)

    task.wait(0.25)
    timeManager:Emit(unit.Megaphone)
    timeManager:Toggle(unit.Megaphone, false, nil, true)
    weldRika(unit, true)
end

return Skill
