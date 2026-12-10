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

    local UnitStats = params.UnitStats or {}
    local Range = UnitStats.Range or 20

    -- Start
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:GiveTasks(sound)

    local animationTrack = timeManager:PlayAnimation(
        unit,
        Animations:FindFirstChildOfClass("Animation"),
        Enum.AnimationPriority.Action3,
        false
    )
    VFXMaid:GiveTasks(sound, animationTrack)

    local Model = Meshes.atk1.slash:Clone()
    Model.root.CFrame = UnitRootPartCFrame
    Model.Parent = EffectsFolder
    VFXMaid:AddVFX(Model, 6)
    timeManager:Emit(Model)
    task.wait(0.9)

    local thread = task.spawn(function()
        local s1 = Meshes.atk1:FindFirstChild("cortefinal"):Clone()
        s1.Parent = EffectsFolder
        s1.root.CFrame = UnitRootPartCFrame * CFrame.new(0, 0, -3.5)
        VFXMaid:AddVFX(s1, 5)

        local startCFrame = s1.root.CFrame
        local endCFrame = startCFrame * CFrame.new(0, 0, -Range)

        TweenService:Create(s1.root, TweenInfo.new(0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), {
            CFrame = endCFrame
        }):Play()

        task.wait(0.5)
        timeManager:Emit(s1.Model.af)

        local _midPos = startCFrame.Position:Lerp(endCFrame.Position, 0.5)
        for i, v in pairs(s1.root:GetChildren()) do
            if v:IsA("Beam") then
                TweenService:Create(v, TweenInfo.new(0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
                    Width0 = 0,
                    Width1 = 0
                }):Play()
            end
        end

        timeManager:ToggleParticles(s1, false)
    end)
    VFXMaid:AddVFX(thread)
    task.wait(1.5)
end

return Skill
