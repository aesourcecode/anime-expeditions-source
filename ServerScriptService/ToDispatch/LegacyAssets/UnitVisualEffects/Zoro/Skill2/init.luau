local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Utils = require(Shared:WaitForChild("Utils"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

-- Skill
local Skill = {}

function Skill:Start(unit: Model, extraData)
    local timeManager = extraData.TimeManager
    local task = extraData.TimeManager.task
    local TweenInfo = extraData.TimeManager.TweenInfo
    local TweenService = timeManager.TweenService

    local UnitStats = extraData.UnitStats or {}
    local Range = UnitStats.Range or 20

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = extraData.UnitCFrame
    local TargetRootPartCFrame = extraData.TargetCFrame
    local SavedDirection = UnitRootPartCFrame.LookVector

    local VFXMaid = extraData.VFXMaid

    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:GiveTasks(sound)

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Attack2, Enum.AnimationPriority.Action3)
    VFXMaid:AddVFX(animationTrack)

    Utils:ToggleTrail(unit, true)
    VFXMaid:AddVFX(function()
        Utils:ToggleTrail(unit, false)
    end)

    task.wait(1)
    local Spin = Meshes.Spin:Clone()
    Spin.Parent = EffectsFolder
    Spin.CFrame = UnitRootPartCFrame
    timeManager:Debris(Spin, 0.67)
    VFXMaid:AddVFX(Spin)
    timeManager:Toggle(Spin, true, nil, true)

    task.wait(0.67)
    local Dash = Meshes.Dash:Clone()
    Dash.Parent = EffectsFolder
    Dash.CFrame = UnitRootPartCFrame * CFrame.new(0, 1, -14)
    timeManager:Debris(Dash, 1.5)
    timeManager:Emit(Dash)
    VFXMaid:AddVFX(Dash)
    TweenService:Create(UnitRootPart, TweenInfo.new(0.1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
        CFrame = UnitRootPartCFrame * CFrame.new(0, 0, -Range)
    }):Play()

    task.wait(0.1)
    for i, v in ipairs(Dash:GetDescendants()) do
        if v:IsA("Beam") then
            SkillVFXUtils:TweenTextureSpeed(extraData, v, 0.55, 0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
            task.spawn(function()
                local a = 0.2
                local connection
                connection = game["Run Service"].Heartbeat:Connect(function()
                    a += 0.02
                    v.Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1),
                        NumberSequenceKeypoint.new(0.5, a),
                        NumberSequenceKeypoint.new(1, 1)
                    })
                end)
                task.wait(0.9)
                connection:Disconnect()
            end)
        end
    end

    task.wait(1)
    UnitRootPart.CFrame = UnitRootPartCFrame
end

return Skill
