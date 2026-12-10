local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Utils = require(Shared:WaitForChild("Utils"))

-- Skill
local Skill = {}

function Skill:Start(unit: Model, extraData)
    local timeManager = extraData.TimeManager
    local task = extraData.TimeManager.task
    local TweenInfo = extraData.TimeManager.TweenInfo
    local TweenService = timeManager.TweenService

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = extraData.UnitCFrame
    local TargetRootPartCFrame = extraData.TargetCFrame
    local SavedDirection = UnitRootPartCFrame.LookVector

    local UnitStats = extraData.UnitStats or {}
    local Range = UnitStats.Range or 20

    local VFXMaid = extraData.VFXMaid
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:GiveTasks(sound)

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Attack1, Enum.AnimationPriority.Action3)
    VFXMaid:AddVFX(animationTrack)

    Utils:ToggleTrail(unit, true)
    VFXMaid:AddVFX(function()
        Utils:ToggleTrail(unit, false)
    end)

    task.wait(0.9)
    local Slash = Meshes.Slash:Clone()
    Slash.Parent = EffectsFolder
    Slash.CFrame = UnitRootPartCFrame * CFrame.new(0, 0, -3)
    timeManager:Debris(Slash, 1.5)
    timeManager:Emit(Slash)
    VFXMaid:AddVFX(Slash)

    local Swirl = Meshes.Swirl:Clone()
    Swirl.Parent = EffectsFolder
    Swirl.CFrame = UnitRootPartCFrame
    timeManager:Debris(Swirl, 1.3)
    VFXMaid:AddVFX(Swirl)

    timeManager:Toggle(Swirl, true, nil, true)
    -- lowkey skeptical about this part
    local spin
    spin = RunService.Heartbeat:Connect(function()
        if not Swirl or not Swirl.Parent then
            return
        end
        Swirl.Orientation = Swirl.Orientation + Vector3.new(0, 0, -15)
    end)
    VFXMaid:AddVFX(spin)

    local tween = TweenService:Create(Swirl, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
        Position = (Swirl.CFrame * CFrame.new(0, 0, -Range)).Position
    })
    tween:Play()
    VFXMaid:AddVFX(tween)

    task.wait(0.7)
    timeManager:Toggle(Swirl, false, nil, true)
    local SwirlEnd = Meshes.SwirlEnd:Clone()
    SwirlEnd.Parent = EffectsFolder
    SwirlEnd.CFrame = Swirl.CFrame
    timeManager:Debris(SwirlEnd, 1)
    timeManager:Emit(SwirlEnd)
    VFXMaid:AddVFX(SwirlEnd)
end

return Skill
