local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Modules = script:WaitForChild("Modules")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Emit = require(Modules.emit)
local Types = require(Shared:WaitForChild("Types"))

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
    local VFXManager = params.VFXManager

    local _sound = VFXManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    local animTrack = VFXManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)

    local VoltrakMagicCircle = VFXManager:Clone(Meshes.Voltraakmagiccircle)
    VoltrakMagicCircle.Parent = EffectsFolder
    VoltrakMagicCircle.CFrame = UnitRootPartCFrame + (SavedDirection * 3) + Vector3.new(0, 2.5, 0)
    Emit.enablevfx(VoltrakMagicCircle.Main, true)
    Emit.enablevfx(VoltrakMagicCircle.Main.Beams, false)

    task.wait(0.25)
    Emit.emitvfx(VoltrakMagicCircle.Summon)

    task.wait(0.4)
    animTrack:AdjustSpeed(1.5)

    local beam = VFXManager:Clone(Meshes.VoltraakBeam)
    beam.Parent = EffectsFolder
    beam.CFrame = VoltrakMagicCircle.CFrame
    Emit.enablevfx(beam, true)
    beam.VfxSIDE.Position = beam.Position + Vector3.new(0, -3, 0) + (SavedDirection * 17.5)

    local endpos = UnitRootPartCFrame + (SavedDirection * 35) + Vector3.new(0, 2.5, 0)

    VFXManager:Tween(beam.particles.nd, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
        WorldCFrame = endpos
    })

    local thread = task.spawn(function()
        for i, v in pairs(beam:GetDescendants()) do
            task.spawn(function()
                if v:IsA("Beam") then
                    local oldbeamsize = v.Width0
                    local oldbeamsize2 = v.Width1
                    local oldcurve = v.CurveSize0
                    local oldcruve1 = v.CurveSize1
                    v.Width0 = 0
                    v.Width1 = 0

                    VFXManager:Tween(v, TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.In), {
                        Width0 = oldbeamsize
                    })
                    VFXManager:Tween(v, TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.In), {
                        Width1 = oldbeamsize2
                    })
                    VFXManager:Tween(v, TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.In), {
                        CurveSize0 = oldcurve
                    })
                    VFXManager:Tween(v, TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.In), {
                        CurveSize1 = oldcruve1
                    })

                    task.wait(1)

                    VFXManager:Tween(v, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
                        Width0 = 0
                    }) --tweens for the beams to dissapear smoothly
                    VFXManager:Tween(v, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
                        Width1 = 0
                    })
                    VFXManager:Tween(v, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
                        CurveSize0 = 0
                    })
                    VFXManager:Tween(v, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
                        CurveSize1 = 0
                    })
                end
            end)
        end
    end)
    VFXManager:GiveTask(thread)

    VFXManager:Tween(beam.Lines, TweenInfo.new(2.5, Enum.EasingStyle.Linear, Enum.EasingDirection.In), {
        WorldOrientation = beam.Lines.WorldOrientation + Vector3.new(0, 0, 455)
    })

    task.wait(2)
    Emit.emitvfx(VoltrakMagicCircle.Summon)
    Emit.enablevfx(VoltrakMagicCircle, false)

    Emit.enablevfx(beam, false)
    Emit.enablevfx(beam.Actualbeams, true)
    Emit.enablevfx(beam.Lines, true)
end

return Skill
