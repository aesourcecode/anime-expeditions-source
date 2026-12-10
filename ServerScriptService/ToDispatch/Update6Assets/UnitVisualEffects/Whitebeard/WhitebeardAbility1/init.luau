const TweenService = game:GetService("TweenService")

const SkillVFXUtils = require("@game/ReplicatedStorage/Shared/SkillVFXUtils")
const Timeline = require("@game/ReplicatedStorage/Shared/Timeline")
const Types = require("@game/ReplicatedStorage/Shared/Types")
const WhitebeardTsunami = require("@game/ReplicatedStorage/Shared/WhitebeardTsunami")

const effects = script:WaitForChild("Meshes")
const animations = script:WaitForChild("Animations")

const CHARGE_TIME = 0.4

const WAVE_DEPTH = 150
const WAVE_HEIGHT = 5
const WAVE_FACING = CFrame.Angles(0, math.rad(90), 0)

type Wave = {
    Model: PVInstance,
    Risen: CFrame,
    Crossed: CFrame,
    Sunk: CFrame
}

const Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    const timeManager = params.TimeManager
    const vfxMaid = params.VFXMaid

    const rootPart = unit.HumanoidRootPart :: BasePart
    const origin = params.UnitCFrame

    const waves: { Wave } = {}

    const function raiseWave(side: number)
        const center = Vector3.new(origin.X, rootPart.Position.Y + WAVE_HEIGHT, origin.Z)
        const reach = WhitebeardTsunami.GetAxis(origin) * (WhitebeardTsunami.Distance * side)
        const from = center + reach
        const to = center - reach
        const under = Vector3.new(0, -WAVE_DEPTH, 0)
        const facing = CFrame.lookAt(from, to).Rotation * WAVE_FACING

        const wave: Wave = {
            Model = SkillVFXUtils:Emit(params, effects.Tsunami, CFrame.new(from + under) * facing),
            Risen = CFrame.new(from) * facing,
            Crossed = CFrame.new(to) * facing,
            Sunk = CFrame.new(to + under) * facing
        }
        table.insert(waves, wave)
        return wave
    end

    const function glide(
        model: PVInstance,
        from: CFrame,
        to: CFrame,
        duration: number,
        easingStyle: Enum.EasingStyle,
        easingDirection: Enum.EasingDirection
    )
        SkillVFXUtils:Animate(params, duration, function(alpha)
            model:PivotTo(from:Lerp(to, TweenService:GetValue(alpha, easingStyle, easingDirection)))
        end)
    end

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false))

    const events = {
        {
            Time = CHARGE_TIME,
            action = function()
                SkillVFXUtils:EmitOn(params, effects.ArmCharge, unit:FindFirstChild("Left Arm") :: BasePart)
                SkillVFXUtils:EmitOn(params, effects.ArmCharge, unit:FindFirstChild("Right Arm") :: BasePart)
                SkillVFXUtils:Emit(params, effects.Charge, rootPart:GetPivot())
            end
        },

        {
            Time = WhitebeardTsunami.AppearTime,
            action = function()
                SkillVFXUtils:Emit(params, effects.Punch, rootPart:GetPivot())

                for _, side in WhitebeardTsunami.Sides do
                    const wave = raiseWave(side)
                    glide(
                        wave.Model,
                        wave.Model:GetPivot(),
                        wave.Risen,
                        WhitebeardTsunami.RiseDuration,
                        Enum.EasingStyle.Quart,
                        Enum.EasingDirection.Out
                    )
                end
            end
        },

        {
            Time = WhitebeardTsunami.CrossStartTime,
            action = function()
                for _, wave in waves do
                    glide(
                        wave.Model,
                        wave.Risen,
                        wave.Crossed,
                        WhitebeardTsunami.CrossDuration,
                        Enum.EasingStyle.Linear,
                        Enum.EasingDirection.Out
                    )
                end
            end
        },

        {
            Time = WhitebeardTsunami.CrossEndTime,
            action = function()
                for _, wave in waves do
                    glide(
                        wave.Model,
                        wave.Crossed,
                        wave.Sunk,
                        WhitebeardTsunami.SinkDuration,
                        Enum.EasingStyle.Quad,
                        Enum.EasingDirection.In
                    )
                end
            end
        },

        {
            Time = WhitebeardTsunami.EndTime,
            action = function()
                for _, wave in waves do
                    wave.Model:Destroy()
                end
            end
        }
    }

    vfxMaid:Add(Timeline.Play(timeManager, events))
    timeManager.task.wait(Timeline.GetLength(events))
end

return Skill
