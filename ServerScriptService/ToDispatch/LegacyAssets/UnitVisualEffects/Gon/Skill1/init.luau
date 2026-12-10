-- Directory
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Skill
local Skill = {}

function Skill:Start(unit: Model, extraData)
    local timeManager: typeof(require("@game/ReplicatedStorage/Shared/TimeManager").new()) = extraData.TimeManager
    local task = timeManager.task
    local TweenInfo = timeManager.TweenInfo
    local TweenService = timeManager.TweenService

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = extraData.UnitCFrame
    local TargetRootPartCFrame = extraData.TargetCFrame

    local VFXMaid = extraData.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    local animationTrack = timeManager:PlayAnimation(
        unit,
        Animations:FindFirstChildOfClass("Animation"),
        Enum.AnimationPriority.Action3,
        false
    )
    VFXMaid:AddVFX(animationTrack)

    task.wait(0.5)
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:AddVFX(sound)

    local flash = Meshes.Flash:Clone()
    flash.Parent = unit["Right Arm"]
    VFXMaid:AddVFX(flash)
    timeManager:Emit(flash)

    local rock = Meshes.Rock:Clone()
    rock.Parent = unit["Right Arm"]
    timeManager:Debris(rock, 0.65)
    VFXMaid:AddVFX(rock)

    local lines = Meshes.Lines:Clone()
    lines.Parent = EffectsFolder
    lines.CFrame = UnitRootPartCFrame
    VFXMaid:AddVFX(lines)
    timeManager:Debris(lines, 0.4)

    task.wait(0.3)
    local tween =
        TweenService:Create(UnitRootPart, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
            CFrame = UnitRootPartCFrame
                * CFrame.new(0, 0, -(TargetRootPartCFrame.Position - UnitRootPartCFrame.Position).Magnitude + 2)
        })
    tween:Play()
    VFXMaid:AddVFX(tween)

    local dash = Meshes.Dash:Clone()
    dash.Parent = EffectsFolder
    dash.CFrame = UnitRootPartCFrame
    VFXMaid:AddVFX(dash)
    timeManager:Emit(dash)
    task.wait(0.32)

    local hit = Meshes.Hit:Clone()
    hit.Parent = EffectsFolder
    hit.CFrame = UnitRootPart.CFrame * CFrame.new(0, 0, -1)
    VFXMaid:AddVFX(hit)
    timeManager:Emit(hit)
    task.wait(0.6)

    UnitRootPart.CFrame = UnitRootPartCFrame
end

return Skill
