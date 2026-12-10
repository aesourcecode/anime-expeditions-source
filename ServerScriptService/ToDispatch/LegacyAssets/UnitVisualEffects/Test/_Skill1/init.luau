local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Maid = require("@packages/Maid")
local Types = require(Shared:WaitForChild("Types"))
local Utils = require(Shared:WaitForChild("Utils"))

-- Skill
local Skill = {}

Skill.Information = {
    DelayBeforeAttack = 0.25 + 0.4,
    DelayBetweenTicks = 2 / 5,

    Ticks = 5
}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame

    local SavedDirection = UnitRootPartCFrame.LookVector
    local VFXManager: typeof(require("@game/ReplicatedStorage/Shared/VFXManager").new()) = params.VFXManager
    local VFXMaid: Maid.Class = params.Maid

    Utils:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    local animTrack = Utils:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)

    local MagicCircle = VFXManager:SpawnVFX(Meshes.Voltraakmagiccircle)
    MagicCircle:ParentTo(EffectsFolder)
    MagicCircle:Modify({ CFrame = UnitRootPartCFrame + (SavedDirection * 3) + Vector3.new(0, 2.5, 0) })
    MagicCircle:Toggle({ Object = MagicCircle.Object.Main, State = true })
    MagicCircle:Toggle({ Object = MagicCircle.Object.Main.Beams, State = false })

    task.wait(0.25)
    MagicCircle:Emit({ Object = MagicCircle.Object.Summon })

    task.wait(0.4)
    animTrack:AdjustSpeed(1.5)

    local beam = VFXManager:SpawnVFX(Meshes.VoltraakBeam):Toggle({ State = true }):ParentTo(EffectsFolder)
    beam:Modify({ CFrame = MagicCircle.Object.CFrame })
    beam:Modify({
        Object = beam.Object.VfxSIDE,
        CFrame = (UnitRootPartCFrame - Vector3.new(0, 1.5, 0)) + (SavedDirection * 15)
    })

    local endpos = UnitRootPartCFrame + (SavedDirection * 35) + Vector3.new(0, 2.5, 0)
    local TweenComplete = TweenService:Create(
        beam.Object.particles.nd,
        TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In),
        { WorldCFrame = endpos }
    )
    TweenComplete:Play()

    for i, v in pairs(beam.Object:GetDescendants()) do
        task.spawn(function()
            if v:IsA("Beam") then
                local oldbeamsize = v.Width0
                local oldbeamsize2 = v.Width1
                local oldcurve = v.CurveSize0
                local oldcruve1 = v.CurveSize1
                v.Width0 = 0
                v.Width1 = 0

                local TweenComplete =
                    TweenService:Create(v, TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.In), {
                        Width0 = oldbeamsize
                    })
                TweenComplete:Play()
                local TweenComplete =
                    TweenService:Create(v, TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.In), {
                        Width1 = oldbeamsize2
                    })
                TweenComplete:Play()
                local TweenComplete =
                    TweenService:Create(v, TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.In), {
                        CurveSize0 = oldcurve
                    })
                TweenComplete:Play()
                local TweenComplete =
                    TweenService:Create(v, TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.In), {
                        CurveSize1 = oldcruve1
                    })
                TweenComplete:Play()

                task.wait(1)

                local TweenComplete =
                    TweenService:Create(v, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
                        Width0 = 0
                    }) --tweens for the beams to dissapear smoothly
                TweenComplete:Play()
                local TweenComplete =
                    TweenService:Create(v, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
                        Width1 = 0
                    })
                TweenComplete:Play()
                local TweenComplete =
                    TweenService:Create(v, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
                        CurveSize0 = 0
                    })
                TweenComplete:Play()
                local TweenComplete =
                    TweenService:Create(v, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
                        CurveSize1 = 0
                    })
                TweenComplete:Play()
            end
        end)
    end
    local TweenComplete =
        TweenService:Create(beam.Object.Lines, TweenInfo.new(2.5, Enum.EasingStyle.Linear, Enum.EasingDirection.In), {
            WorldOrientation = beam.Object.Lines.WorldOrientation + Vector3.new(0, 0, 455)
        })
    TweenComplete:Play()

    task.wait(2)
    MagicCircle:Emit({ Object = MagicCircle.Object.Summon })
    MagicCircle:Toggle({ State = false })

    beam:Toggle({ State = false })
    beam:Toggle({ Object = beam.Object.Actualbeams, State = true })
    beam:Toggle({ Object = beam.Object.Lines, State = true })
    VFXManager:ClearAll()
end

return Skill
