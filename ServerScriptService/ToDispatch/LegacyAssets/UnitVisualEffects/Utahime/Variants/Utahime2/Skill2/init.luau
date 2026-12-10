local TweenService = game:GetService("TweenService")

-- Directory
local Modules = script:WaitForChild("Modules")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Emit = require(Modules.emit)

-- Skill
local Skill = {}

Skill.Information = {
    DelayBeforeAttack = 0.4 + 0.43,
    DelayBetweenTicks = { 0.44, 0.45, 0.11 },

    Ticks = 3,

    DelayAfterAttack = 1
}

function Skill:Start(unit: Model, extraData)
    local timeManager = extraData.TimeManager
    local task = timeManager.task
    local TweenInfo = timeManager.TweenInfo

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = extraData.UnitCFrame
    local TargetRootPartCFrame = extraData.TargetCFrame

    local VFXMaid = extraData.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill2, Enum.AnimationPriority.Action3, false)
    VFXMaid:AddVFX(animationTrack)

    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:AddVFX(sound)

    task.wait(0.2)
    local leftarm = Meshes.Arm.Arm:Clone()
    leftarm.Parent = unit["Left Arm"]
    VFXMaid:AddVFX(leftarm)
    local rightarm = Meshes.Arm.Arm:Clone()
    rightarm.Parent = unit["Right Arm"]
    VFXMaid:AddVFX(rightarm)

    task.wait(0.2)
    local lunge = Meshes.Lunge:Clone()
    lunge.Parent = EffectsFolder
    lunge.CFrame = UnitRootPartCFrame
    timeManager:Emit(lunge)
    VFXMaid:AddVFX(lunge)

    local tinfo = TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
    local goalCFrame = UnitRootPartCFrame
        * CFrame.new(0, 0, -(TargetRootPartCFrame.Position - UnitRootPartCFrame.Position).Magnitude + 2)
    local tween = TweenService:Create(UnitRootPart, tinfo, { CFrame = goalCFrame })
    tween:Play()
    VFXMaid:AddVFX(tween)

    task.wait(0.43)
    local punch1 = Meshes.Punch1:Clone()
    punch1.Parent = EffectsFolder
    punch1.CFrame = UnitRootPart.CFrame
    timeManager:Emit(punch1)
    VFXMaid:AddVFX(punch1)

    task.wait(0.44)
    local punch2 = Meshes.Punch2:Clone()
    punch2.Parent = EffectsFolder
    punch2.CFrame = UnitRootPart.CFrame
    timeManager:Emit(punch2)
    VFXMaid:AddVFX(punch2)

    task.wait(0.45)
    local spin = Meshes.Spin:Clone()
    spin.Parent = EffectsFolder
    spin.CFrame = UnitRootPart.CFrame
    timeManager:Emit(spin)
    VFXMaid:AddVFX(spin)

    task.wait(0.11)
    local kick = Meshes.Kick:Clone()
    kick.Parent = EffectsFolder
    kick.CFrame = UnitRootPart.CFrame
    timeManager:Emit(kick)
    VFXMaid:AddVFX(kick)

    task.wait(0.2)
    Emit.enablevfx(rightarm, false)
    Emit.enablevfx(leftarm, false)

    task.wait(0.4)
    local TP = timeManager:CastVFX(Meshes.TP, UnitRootPartCFrame)
    VFXMaid:AddVFX(TP)
    UnitRootPart.CFrame = UnitRootPartCFrame
end

return Skill
