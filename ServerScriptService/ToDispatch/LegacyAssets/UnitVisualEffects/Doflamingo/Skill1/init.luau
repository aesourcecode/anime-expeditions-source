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
function Bezier(t, p0, p1, p2)
    return (1 - t) ^ 2 * p0 + 2 * (1 - t) * t * p1 + t ^ 2 * p2
end

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local TweenInfo = timeManager.TweenInfo
    local TweenService = timeManager.TweenService

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    -- Start
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(sound, animationTrack)

    local function attackslashes(attack, multio)
        local thread = task.spawn(function()
            local info = TweenInfo.new(0.15, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
            local goalCFrame = UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * (4 * multio))
            local tween = TweenService:Create(UnitRootPart, info, { CFrame = goalCFrame })
            tween:Play()
            VFXMaid:AddVFX(tween)

            task.wait(0.05)

            local Slash = attack:Clone()
            Slash.Parent = EffectsFolder
            Slash:PivotTo(goalCFrame)
            timeManager:Emit(Slash)
            VFXMaid:AddVFX(Slash)
        end)
        VFXMaid:AddVFX(thread)
    end

    task.wait(0.2)
    attackslashes(Meshes.Slashes.slash1, 1)

    task.wait(0.5)
    attackslashes(Meshes.Slashes.slash2, 1.5)

    task.wait(0.3)
    attackslashes(Meshes.Slashes.slash3, 3)

    task.wait(0.55)
    attackslashes(Meshes.Slashes.slash4, 5)

    task.wait(0.2)
    local Main = Meshes.EndIMpact:Clone()
    Main:PivotTo(UnitRootPart.CFrame)
    Main.Parent = EffectsFolder
    timeManager:Emit(Main)
    VFXMaid:AddVFX(Main)

    task.wait(0.45)

    task.wait(0.05)
    UnitRootPart.CFrame = UnitRootPartCFrame
end

return Skill
