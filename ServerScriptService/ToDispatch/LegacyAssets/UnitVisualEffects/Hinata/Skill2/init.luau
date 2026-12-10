local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

-- Skill
local Skill = {}

local function rand(min, max)
    return math.random() * (max - min) + min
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
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill2, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    task.wait(1.2)
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:AddVFX(sound)

    local Charge = Meshes["FragmentedbarrageCharge"]:Clone()
    Charge:PivotTo(UnitRootPart.CFrame + Vector3.new(0, 1.4, 0))
    Charge.Parent = EffectsFolder
    VFXMaid:AddVFX(Charge)
    timeManager:Emit(Charge)
    timeManager:GetMeshEmitter():AbsoluteEmit(Charge)

    task.wait(0.4)

    local MainFX = Meshes["Atk2Enable"]:Clone()
    MainFX:PivotTo(
        CFrame.lookAt(TargetRootPartCFrame.Position, TargetRootPartCFrame.Position + SavedDirection)
                * CFrame.Angles(0, 0, math.rad(5))
            + Vector3.new(0, 4, 0)
    )
    MainFX.Parent = EffectsFolder
    VFXMaid:AddVFX(MainFX)
    timeManager:Emit(MainFX)

    for i, v in pairs(MainFX:GetDescendants()) do -- beam magic
        local thread = task.spawn(function()
            if v:IsA("Beam") then
                v.Enabled = true
                local oldbeamsize = v.Width0
                local oldbeamsize2 = v.Width1
                local oldcurve = v.CurveSize0
                local oldcruve1 = v.CurveSize1
                v.Width0 = 0
                v.Width1 = 0
                local TweenComplete =
                    TweenService:Create(v, TweenInfo.new(0.3, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
                        Width0 = oldbeamsize
                    })
                TweenComplete:Play()
                local TweenComplete =
                    TweenService:Create(v, TweenInfo.new(0.3, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
                        Width1 = oldbeamsize2
                    })
                TweenComplete:Play()

                task.wait(2)
                local TweenComplete =
                    TweenService:Create(v, TweenInfo.new(0.6, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
                        Width0 = 0
                    })
                TweenComplete:Play()
                local TweenComplete =
                    TweenService:Create(v, TweenInfo.new(0.7, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
                        Width1 = 0
                    })
                TweenComplete:Play()
            end
        end)
        VFXMaid:AddVFX(thread)
    end
    task.wait(0.04)
    for i, v in pairs(MainFX:GetDescendants()) do
        local thread = task.spawn(function()
            if v:IsA("ParticleEmitter") then
                if v.Parent.Name == "ABC" then
                else
                    v.TimeScale = 0
                    task.wait(2)
                    v.TimeScale = 1
                end
            end
        end)
        VFXMaid:AddVFX(thread)
    end
    task.wait(2)

    local Finalemit = Meshes["emittttexplosion"]:Clone()
    Finalemit:PivotTo(MainFX.CFrame)
    Finalemit.Parent = EffectsFolder
    VFXMaid:AddVFX(Finalemit)
    timeManager:Emit(Finalemit)

    local ADditonalFX = Meshes["FragmentedBarrageSlash"]:Clone()
    ADditonalFX:PivotTo(UnitRootPart.CFrame)
    ADditonalFX.Parent = EffectsFolder
    VFXMaid:AddVFX(ADditonalFX)
    timeManager:Emit(ADditonalFX)
    timeManager:GetMeshEmitter():AbsoluteEmit(ADditonalFX)
    local info = TweenInfo.new(1.6, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
    local tween = TweenService:Create(Finalemit.Emitabaababab.BeamLins, info, {
        Orientation = Finalemit.Emitabaababab.BeamLins.Orientation + Vector3.new(0, 455, 0)
    })
    tween:Play()

    for i, v in pairs(Finalemit.Emitabaababab.BeamLins:GetDescendants()) do -- beam magic
        local thread = task.spawn(function()
            if v:IsA("Beam") then
                v.Enabled = true
                local oldbeamsize = v.Width0
                local oldbeamsize2 = v.Width1
                local oldcurve = v.CurveSize0
                local oldcruve1 = v.CurveSize1
                v.Width0 = 0
                v.Width1 = 0

                task.wait(0.17)
                local TweenComplete =
                    TweenService:Create(v, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
                        Width0 = 0
                    }) --tweens for the beams to dissapear smoothly
                TweenComplete:Play()
                local TweenComplete =
                    TweenService:Create(v, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
                        Width1 = 0
                    })
                TweenComplete:Play()

                SkillVFXUtils:TweenTextureSpeed(params, v, 0.7, 0.05, Enum.EasingStyle.Linear, Enum.EasingDirection.In) --tweens for the beams to dissapear smoothly
                local TweenComplete =
                    TweenService:Create(v.Parent, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
                        WorldPosition = v.Parent.WorldPosition + Vector3.new(0, -25, 0)
                    }) --tweens for the beams to dissapear smoothly
                TweenComplete:Play()
            end
        end)
        VFXMaid:AddVFX(thread)
    end
end

return Skill
