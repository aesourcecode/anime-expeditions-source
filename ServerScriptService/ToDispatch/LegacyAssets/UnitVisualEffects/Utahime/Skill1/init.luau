-- Directory
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Skill
local Skill = {}

function Skill:Start(unit: Model, extraData)
    local timeManager = extraData.TimeManager
    local task = timeManager.task
    local TweenInfo = timeManager.TweenInfo
    local TweenService = timeManager.TweenService

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = extraData.UnitCFrame
    local TargetRootPartCFrame = extraData.TargetCFrame

    local VFXMaid = extraData.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:AddVFX(animationTrack)

    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:AddVFX(sound)

    task.wait(0.27)
    local leftarm = Meshes.Arm.Arm:Clone()
    leftarm.Parent = unit["Left Arm"]
    VFXMaid:AddVFX(leftarm)

    local rightarm = Meshes.Arm.Arm:Clone()
    rightarm.Parent = unit["Right Arm"]
    VFXMaid:AddVFX(rightarm)

    local TP = timeManager:CastVFX(Meshes.TP, UnitRootPartCFrame)
    VFXMaid:AddVFX(TP)

    local tinfo = TweenInfo.new(0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
    local goalCFrame = UnitRootPartCFrame
        * CFrame.new(0, 0, -(TargetRootPartCFrame.Position - UnitRootPartCFrame.Position).Magnitude + 2)
    local tween = TweenService:Create(UnitRootPart, tinfo, { CFrame = goalCFrame })
    tween:Play()
    VFXMaid:AddVFX(tween)

    local vfxCFrame = CFrame.new(TargetRootPartCFrame.Position) * CFrame.Angles(UnitRootPartCFrame:ToOrientation())

    task.wait(0.2)
    local punch = Meshes.Punch:Clone()
    punch.Parent = EffectsFolder
    punch.CFrame = vfxCFrame
    timeManager:Emit(punch)
    VFXMaid:AddVFX(punch)

    task.wait(0.33)
    local punch2 = Meshes.Punch:Clone()
    punch2.Parent = EffectsFolder
    punch2.CFrame = vfxCFrame
    timeManager:Emit(punch2)
    VFXMaid:AddVFX(punch2)

    task.wait(0.65)
    local downpunc = Meshes.Down:Clone()
    downpunc.Parent = EffectsFolder
    downpunc.CFrame = vfxCFrame
    timeManager:Emit(downpunc)
    VFXMaid:AddVFX(downpunc)
    timeManager:Debris(downpunc, 1.5)

    task.wait(0.4)
    local spin = Meshes.Spin:Clone()
    spin.Parent = EffectsFolder
    spin.CFrame = vfxCFrame
    timeManager:Emit(spin)
    VFXMaid:AddVFX(spin)

    task.wait(0.1)
    local side = Meshes.Side:Clone()
    side.Parent = EffectsFolder
    side.CFrame = vfxCFrame
    timeManager:Emit(side)
    VFXMaid:AddVFX(side)

    task.wait(0.3)
    local TP = timeManager:CastVFX(Meshes.TP, UnitRootPartCFrame)
    VFXMaid:AddVFX(TP)

    UnitRootPart.CFrame = UnitRootPartCFrame
    timeManager:Toggle(rightarm, false, nil, true)
    timeManager:Toggle(leftarm, false, nil, true)
end

return Skill
