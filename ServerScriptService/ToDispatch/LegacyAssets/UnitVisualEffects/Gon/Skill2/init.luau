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

    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    local animationTrack = timeManager:PlayAnimation(
        unit,
        Animations:FindFirstChildOfClass("Animation"),
        Enum.AnimationPriority.Action3,
        false
    )
    VFXMaid:GiveTasks(sound, animationTrack)

    task.wait(0.3)
    local flash = Meshes.Flash:Clone()
    flash.Parent = unit["Right Arm"]
    VFXMaid:AddVFX(flash)
    timeManager:Emit(flash)

    local paper = Meshes.Paper:Clone()
    paper.Parent = unit["Right Arm"]
    timeManager:Debris(paper, 0.67)
    VFXMaid:AddVFX(paper)

    task.wait(0.67) ---RAAAAGHH SIIIX SEEVENNNN
    local shoot = Meshes.Shoot:Clone()
    shoot.Parent = EffectsFolder
    shoot.CFrame = UnitRootPartCFrame
    VFXMaid:AddVFX(shoot)
    timeManager:Emit(shoot)

    local projectile = Meshes.Projectile:Clone()
    projectile.Parent = EffectsFolder
    projectile.CFrame = UnitRootPartCFrame
    VFXMaid:AddVFX(projectile)

    local tween = TweenService:Create(projectile, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
        Position = TargetRootPartCFrame.Position
    })
    tween:Play()
    VFXMaid:AddVFX(tween)

    task.wait(0.25)
    timeManager:Toggle(projectile, false, nil, true)

    local impact = Meshes.Impact:Clone()
    impact.Parent = EffectsFolder
    impact.CFrame = TargetRootPartCFrame
    VFXMaid:AddVFX(impact)
    timeManager:Emit(impact)

    local wave = Meshes.wave:Clone()
    wave.Parent = EffectsFolder
    wave.CFrame = TargetRootPartCFrame
    VFXMaid:AddVFX(wave)

    local tweena = TweenService:Create(
        wave,
        TweenInfo.new(0.1, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
        { Size = Vector3.new(11, 11, 11), Transparency = 1 }
    )
    tweena:Play()
    VFXMaid:AddVFX(tweena)
    timeManager:Debris(wave, 0.1)
end

return Skill
