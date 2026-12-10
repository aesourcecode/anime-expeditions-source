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

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = extraData.UnitCFrame
    local TargetRootPartCFrame = extraData.TargetCFrame

    local VFXMaid = extraData.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:AddVFX(animationTrack)

    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:AddVFX(sound)

    task.wait(0.5)

    local Spin = Meshes.Spin:Clone()
    Spin.Parent = EffectsFolder
    Spin.CFrame = UnitRootPartCFrame
    VFXMaid:AddVFX(Spin)

    timeManager:Toggle(Spin, true, nil, true)
    task.wait(1.1)
    timeManager:Toggle(Spin, false, nil, true)
end

return Skill
