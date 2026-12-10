const SkillVFXUtils = require("@game/ReplicatedStorage/Shared/SkillVFXUtils")
const Timeline = require("@game/ReplicatedStorage/Shared/Timeline")
const Types = require("@game/ReplicatedStorage/Shared/Types")

const meshes = script:WaitForChild("Meshes")
const sounds = script:WaitForChild("Sounds")
const animations = script:WaitForChild("Animations")

const SOUND_TIME = 0.7
const ROAR_TIME = 1.6
const END_TIME = 5.2

const Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    const timeManager = params.TimeManager
    const vfxMaid = params.VFXMaid
    const rootPart = unit.PrimaryPart :: BasePart

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill4, Enum.AnimationPriority.Action3, false))

    vfxMaid:Add(Timeline.Play(timeManager, {
        {
            Time = SOUND_TIME,
            action = function()
                SkillVFXUtils:PlaySound(params, sounds, rootPart)
            end
        },
        {
            Time = ROAR_TIME,
            action = function()
                SkillVFXUtils:Emit(params, meshes.FX, rootPart.CFrame)
            end
        }
    }))
    timeManager.task.wait(END_TIME)
end

return Skill
