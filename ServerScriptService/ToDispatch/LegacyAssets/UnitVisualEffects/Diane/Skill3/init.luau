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
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Attack3, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(sound, animationTrack)

    task.wait(0.65)
    local atd = Meshes.Attack3.AtDiane:Clone()
    atd.Parent = EffectsFolder
    atd:PivotTo(UnitRootPartCFrame + Vector3.new(0, -1.25, 0))
    timeManager:Emit(atd)
    VFXMaid:AddVFX(atd)
    timeManager:GetMeshEmitter():AbsoluteEmit(atd.UpTrial)

    task.wait(1)
    local AtDianne = Meshes.Attack3.Dianmner:Clone()
    AtDianne.Parent = EffectsFolder
    AtDianne:PivotTo(TargetRootPartCFrame)
    timeManager:Emit(AtDianne)
    VFXMaid:AddVFX(AtDianne)

    task.wait(0.6)
    local Stupidrock = Meshes.Attack3.input:Clone()
    Stupidrock.Parent = EffectsFolder
    Stupidrock.Position = AtDianne.DianneDownwardHit.BottomUno.Position + Vector3.new(0, -10, 0)
    timeManager:Toggle(Stupidrock, true, nil, true)
    VFXMaid:AddVFX(Stupidrock)

    for i, v in pairs(AtDianne.DianneDownwardHit.BottomDos.Beams2:GetDescendants()) do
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
                    TweenService:Create(v, TweenInfo.new(0.25, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
                        Width0 = oldbeamsize
                    })
                TweenComplete:Play()
                local TweenComplete =
                    TweenService:Create(v, TweenInfo.new(0.25, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
                        Width1 = oldbeamsize2
                    })
                TweenComplete:Play()
                local TweenComplete =
                    TweenService:Create(v, TweenInfo.new(0.25, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
                        CurveSize0 = oldcurve
                    })
                TweenComplete:Play()
                local TweenComplete =
                    TweenService:Create(v, TweenInfo.new(0.25, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
                        CurveSize1 = oldcruve1
                    })
                TweenComplete:Play()

                task.wait(0.25)
                local TweenComplete =
                    TweenService:Create(v, TweenInfo.new(0.9, Enum.EasingStyle.Linear, Enum.EasingDirection.In), {
                        Width0 = 0
                    }) --tweens for the beams to dissapear smoothly
                TweenComplete:Play()
                local TweenComplete =
                    TweenService:Create(v, TweenInfo.new(0.9, Enum.EasingStyle.Linear, Enum.EasingDirection.In), {
                        Width1 = 0
                    })
                TweenComplete:Play()

                SkillVFXUtils:TweenTextureSpeed(params, v, 1, 0.05, Enum.EasingStyle.Linear, Enum.EasingDirection.In) --tweens for the beams to dissapear smoothly
            end
        end)
        VFXMaid:AddVFX(thread)
    end

    local oldsize = Stupidrock.Size
    Stupidrock.Size = Vector3.new(0, 0, 0)
    TweenService:Create(Stupidrock, TweenInfo.new(2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
        Size = oldsize,
        Position = Stupidrock.Position + Vector3.new(0, 30, 0)
    }):Play()
    task.wait(0.8)

    task.wait(0.55)
    local Tp = Meshes.Attack3.DianeTp:Clone()
    Tp.Parent = EffectsFolder
    Tp.Position = UnitRootPart.Position
    VFXMaid:AddVFX(Tp)
    timeManager:Emit(Tp)

    task.wait(0.05)
    UnitRootPart.CFrame = TargetRootPartCFrame + Vector3.new(0, 45, 0)

    task.wait(0.05)
    Tp.Position = unit.Torso.Position
    timeManager:Emit(Tp)
    TweenService:Create(UnitRootPart, TweenInfo.new(0.7, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
        CFrame = TargetRootPartCFrame + Vector3.new(0, 30, 0)
    }):Play()

    task.wait(0.5)
    TweenService:Create(UnitRootPart, TweenInfo.new(0.8, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut), {
        CFrame = TargetRootPartCFrame + Vector3.new(0, 0, 0)
    }):Play()

    task.wait(0.35)
    timeManager:AdjustSpeed(animationTrack, 1.55)

    local StartImp = Meshes.Attack3.DiannRockHit:Clone()
    StartImp.Parent = EffectsFolder
    StartImp.Position = Stupidrock.Position + Vector3.new(0, 7, 0)
    timeManager:Emit(StartImp)
    VFXMaid:AddVFX(StartImp)

    for i, v in pairs(StartImp:GetDescendants()) do
        local thread = task.spawn(function()
            if v:IsA("ParticleEmitter") then
                task.wait(0.05)
                v.TimeScale = 0.01

                task.wait(0.25)
                v.TimeScale = 1
            end
        end)
        VFXMaid:AddVFX(thread)
    end

    task.wait(0.35)
    TweenService:Create(Stupidrock, TweenInfo.new(0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
        Position = Stupidrock.Position + Vector3.new(0, -33, 0)
    }):Play()
    timeManager:Toggle(Stupidrock, false, nil, true)

    task.wait(0.25)
    local Lastimpact = Meshes.Attack3.BottomLast:Clone()
    Lastimpact.Parent = EffectsFolder
    Lastimpact.Position = AtDianne.DianneDownwardHit.BottomDos.Position
    timeManager:Emit(Lastimpact)
    VFXMaid:AddVFX(Lastimpact)

    for i, v in pairs(Lastimpact.Beams2:GetDescendants()) do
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
                    TweenService:Create(v, TweenInfo.new(0.25, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
                        Width0 = oldbeamsize
                    })
                TweenComplete:Play()

                local TweenComplete =
                    TweenService:Create(v, TweenInfo.new(0.25, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
                        Width1 = oldbeamsize2
                    })
                TweenComplete:Play()

                local TweenComplete =
                    TweenService:Create(v, TweenInfo.new(0.25, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
                        CurveSize0 = oldcurve
                    })
                TweenComplete:Play()

                local TweenComplete =
                    TweenService:Create(v, TweenInfo.new(0.25, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
                        CurveSize1 = oldcruve1
                    })
                TweenComplete:Play()

                task.wait(0.25)
                local TweenComplete =
                    TweenService:Create(v, TweenInfo.new(1.9, Enum.EasingStyle.Linear, Enum.EasingDirection.In), {
                        Width0 = 0
                    }) --tweens for the beams to dissapear smoothly
                TweenComplete:Play()

                local TweenComplete =
                    TweenService:Create(v, TweenInfo.new(1.9, Enum.EasingStyle.Linear, Enum.EasingDirection.In), {
                        Width1 = 0
                    })
                TweenComplete:Play()

                SkillVFXUtils:TweenTextureSpeed(params, v, 2, 0.05, Enum.EasingStyle.Linear, Enum.EasingDirection.In) --tweens for the beams to dissapear smoothly
            end
        end)

        VFXMaid:AddVFX(thread)
    end

    task.wait(0.5)
    Tp.Position = unit.Torso.Position
    timeManager:Emit(Tp)

    task.wait(0.05)
    UnitRootPart.CFrame = UnitRootPartCFrame

    task.wait(0.05)
    Tp.Position = unit.Torso.Position
    timeManager:Emit(Tp)
end

return Skill
