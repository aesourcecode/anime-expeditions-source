--[[

RukiaEVOAbility1

RukiaEVO's Bankai ability: the Bankai effect bursts around her as she releases it.

--]]

const SkillVFXUtils = require("@game/ReplicatedStorage/Shared/SkillVFXUtils")
const Timeline = require("@game/ReplicatedStorage/Shared/Timeline")
const Types = require("@game/ReplicatedStorage/Shared/Types")

const effects = script:WaitForChild("Meshes")
const animations = script:WaitForChild("Animations")

const BANKAI_TIME = 0.35
const ANIMATION_LENGTH = 4.467

const Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    const timeManager = params.TimeManager
    const vfxMaid = params.VFXMaid

    const rootPart = unit.HumanoidRootPart :: BasePart

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill4, Enum.AnimationPriority.Action, false))

    const events = {
        {
            Time = BANKAI_TIME,
            action = function()
                SkillVFXUtils:Emit(params, effects.Bankai, rootPart.CFrame)
            end
        }
    }

    vfxMaid:Add(Timeline.Play(timeManager, events))
    timeManager.task.wait(ANIMATION_LENGTH)
end

return Skill
