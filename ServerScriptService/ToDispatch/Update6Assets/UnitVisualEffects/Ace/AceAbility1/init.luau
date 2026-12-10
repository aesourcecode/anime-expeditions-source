const SkillVFXUtils = require("@game/ReplicatedStorage/Shared/SkillVFXUtils")
const Timeline = require("@game/ReplicatedStorage/Shared/Timeline")
const Types = require("@game/ReplicatedStorage/Shared/Types")

const effects = script:WaitForChild("Meshes")
const animations = script:WaitForChild("Animations")

const SPAWN_TIME = 0.5
const ORB_TIME = 0.8
const DOWN_TIME = 2.3
const RELEASE_TIME = 2.7

const SPAWN_OFFSET = Vector3.new(0, 0.25, 0)

const Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    const timeManager = params.TimeManager
    const particles = timeManager:GetParticles()
    const vfxMaid = params.VFXMaid

    const rootPart = unit.HumanoidRootPart :: BasePart
    const startDelay = math.max((params.Duration or RELEASE_TIME) - RELEASE_TIME, 0)

    local fx: PVInstance

    const function emitPart(partName: string)
        particles:AbsoluteEmit(fx:FindFirstChild(partName))
    end

    const events = {
        {
            Time = startDelay,
            action = function()
                vfxMaid:GiveTasks(
                    timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false)
                )
            end
        },

        {
            Time = startDelay + SPAWN_TIME,
            action = function()
                fx = SkillVFXUtils:Spawn(params, effects.FX, rootPart:GetPivot() + SPAWN_OFFSET)
                emitPart("BTM")
            end
        },

        {
            Time = startDelay + ORB_TIME,
            action = function()
                emitPart("Orb")
            end
        },

        {
            Time = startDelay + DOWN_TIME,
            action = function()
                emitPart("down")
            end
        },

        {
            Time = startDelay + RELEASE_TIME,
            action = function()
                emitPart("Impact")
            end
        }
    }

    vfxMaid:Add(Timeline.Play(timeManager, events))
    timeManager.task.wait(Timeline.GetLength(events))
end

return Skill
