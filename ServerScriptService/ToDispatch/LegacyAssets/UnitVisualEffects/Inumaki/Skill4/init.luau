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

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = extraData.UnitCFrame
    local TargetRootPartCFrame = extraData.TargetCFrame

    local VFXMaid = extraData.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:AddVFX(sound)

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill2, Enum.AnimationPriority.Action3, false)
    VFXMaid:AddVFX(animationTrack)

    task.wait(0.7)

    local Main = Meshes.CrushVfx:Clone()
    Main:PivotTo(TargetRootPartCFrame)
    Main.Parent = EffectsFolder
    timeManager:Emit(Main)
    VFXMaid:AddVFX(Main)

    task.wait(2)
    -- extra code for emitting meshes tba
end

return Skill
