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

    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:AddVFX(sound)

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill2, Enum.AnimationPriority.Action3, false)
    VFXMaid:AddVFX(animationTrack)

    task.wait(1.2)
    local Orbbb = Meshes.JudrajimOrb:Clone()
    Orbbb.Parent = EffectsFolder
    Orbbb.Position = UnitRootPart.Position + Vector3.new(0, 6.5, 0)
    timeManager:Toggle(Orbbb.Main, true, nil, true)
    timeManager:Emit(Orbbb.endem)
    VFXMaid:AddVFX(Orbbb)
    timeManager:AdjustAnimationTrack(animationTrack, 1.2)

    local TweenComplete =
        TweenService:Create(Orbbb, TweenInfo.new(4, Enum.EasingStyle.Linear, Enum.EasingDirection.In), {
            Position = Orbbb.Position + Vector3.new(0, 10, 0)
        })
    TweenComplete:Play()
    VFXMaid:AddVFX(TweenComplete)

    task.wait(0.6)
    local Lightningstrike = Meshes.Lightningstrike:Clone()
    Lightningstrike.Parent = EffectsFolder
    VFXMaid:AddVFX(Lightningstrike)
    timeManager:AdjustAnimationTrack(animationTrack, 1)

    for i = 0, 7, 1 do
        task.wait(0.4)
        Lightningstrike.Position = UnitRootPart.Position + Vector3.new(math.random(-25, 25), -1.2, math.random(-25, 25))
        timeManager:Emit(Lightningstrike)
    end
    timeManager:Toggle(Orbbb.Main, false, nil, true)

    task.wait(0.1)
    timeManager:Emit(Orbbb.endem)
end

return Skill
