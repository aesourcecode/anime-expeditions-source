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

    -- Start
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    local animationTrack = timeManager:PlayAnimation(
        unit,
        Animations:FindFirstChildOfClass("Animation"),
        Enum.AnimationPriority.Action3,
        false
    )
    VFXMaid:GiveTasks(sound, animationTrack)

    local UnitStats = params.UnitStats or {}
    local Range = UnitStats.Range or 20

    local Model = Meshes.atk2.Model:Clone()
    Model.part.CFrame = UnitRootPartCFrame
    Model.Parent = EffectsFolder
    VFXMaid:AddVFX(Model, 6)
    timeManager:Emit(Model)
    task.wait(0.725)

    local emit = Meshes.atk2.emit:Clone()
    emit.root.CFrame = UnitRootPartCFrame
    emit.Parent = EffectsFolder
    VFXMaid:AddVFX(emit, 6)
    timeManager:Emit(emit)

    local thread = task.spawn(function()
        local s1 = Meshes.atk2:FindFirstChild("corte1"):Clone()
        s1.Parent = EffectsFolder
        s1.part.CFrame = UnitRootPartCFrame
        VFXMaid:AddVFX(s1, 5)

        local startPos = s1.part.Position
        local endPos = (UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * Range)).Position

        local distance = Range
        local duration = 0.35

        local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)
        local tween = TweenService:Create(s1.part, tweenInfo, {
            CFrame = CFrame.new(endPos) * CFrame.Angles(TargetRootPartCFrame:ToEulerAnglesXYZ())
        })
        tween:Play()

        local connection = tween.Completed:Once(function()
            local impact = Meshes.atk2.impact:Clone()
            impact.Part.CFrame = s1.part.CFrame * CFrame.new(0, 1, 0)
            impact.Parent = EffectsFolder
            VFXMaid:AddVFX(impact, 6)
            timeManager:Emit(impact)

            for _, v in pairs(s1.part:GetChildren()) do
                if v:IsA("Beam") then
                    TweenService:Create(v, TweenInfo.new(0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
                        Width0 = 0,
                        Width1 = 0
                    }):Play()
                end
            end
            timeManager:ToggleParticles(s1, false)
        end)
        VFXMaid:AddVFX(connection)
    end)
    VFXMaid:AddVFX(thread)
    task.wait(0.1)

    local atk = Meshes.atk2.atk:Clone()
    atk.part.CFrame = UnitRootPartCFrame
    atk.Parent = EffectsFolder
    VFXMaid:AddVFX(atk, 6)
    timeManager:Emit(atk)
end

return Skill
