const SkillVFXUtils = require("@game/ReplicatedStorage/Shared/SkillVFXUtils")
const Timeline = require("@game/ReplicatedStorage/Shared/Timeline")
const Types = require("@game/ReplicatedStorage/Shared/Types")

const effects = script:WaitForChild("Meshes")
const animations = script:WaitForChild("Animations")

const AURA_TIME = 0.25
const LOW_ICE_TIME = 1
const TALL_ICE_TIME = 1.333
const SINK_TIME = 2.5
const SINK_DURATION = 0.6
const SINK_MARGIN = 1

const GROUND_OFFSET = CFrame.new(0, -1.5, 0)

const Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    const timeManager = params.TimeManager
    const vfxMaid = params.VFXMaid

    const rootPart = unit.HumanoidRootPart :: BasePart
    const groundCFrame = params.TargetCFrame * GROUND_OFFSET

    vfxMaid:GiveTasks(
        timeManager:PlayAnimation(unit, animations.UnitMove1, Enum.AnimationPriority.Action, false),
        timeManager:PlayAnimation(unit, animations.WingsMove1, Enum.AnimationPriority.Action, false),
        timeManager:PlayAnimation(unit, animations.TailMove1, Enum.AnimationPriority.Action, false)
    )

    local lowIce: PVInstance
    local tallIce: Model

    const events = {
        {
            Time = AURA_TIME,
            action = function()
                SkillVFXUtils:Emit(params, effects.Aura, rootPart.CFrame)
            end
        },

        {
            Time = LOW_ICE_TIME,
            action = function()
                SkillVFXUtils:Emit(params, effects.LowImpact, groundCFrame)
                lowIce = SkillVFXUtils:Spawn(params, effects.BaseOfIce, groundCFrame)
            end
        },

        {
            Time = TALL_ICE_TIME,
            action = function()
                SkillVFXUtils:Emit(params, effects.TallImpact, groundCFrame)
                tallIce = SkillVFXUtils:Spawn(params, effects.TopOfIce, groundCFrame) :: Model
            end
        },

        {
            Time = SINK_TIME,
            action = function()
                const lowStart = lowIce:GetPivot()
                const tallStart = tallIce:GetPivot()
                const depth = tallIce:GetExtentsSize().Y + SINK_MARGIN
                const tweenInfo =
                    timeManager.TweenInfo.new(SINK_DURATION, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

                SkillVFXUtils:TweenNumber(params, 0, depth, tweenInfo, function(sunk)
                    const drop = Vector3.new(0, sunk, 0)
                    lowIce:PivotTo(lowStart - drop)
                    tallIce:PivotTo(tallStart - drop)
                end)
            end
        }
    }

    vfxMaid:Add(Timeline.Play(timeManager, events))
    timeManager.task.wait(Timeline.GetLength(events))
end

return Skill
