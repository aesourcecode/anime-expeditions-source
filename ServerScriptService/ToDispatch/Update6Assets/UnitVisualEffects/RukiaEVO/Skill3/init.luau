--[[

Skill3

RukiaEVO blinks in close to the target, slashes, thrusts five times and blinks home.

--]]

const SkillVFXUtils = require("@game/ReplicatedStorage/Shared/SkillVFXUtils")
const Timeline = require("@game/ReplicatedStorage/Shared/Timeline")
const Types = require("@game/ReplicatedStorage/Shared/Types")

const effects = script:WaitForChild("Meshes")
const animations = script:WaitForChild("Animations")

const TELEPORT_TIME = 0
const TELEPORT_DISTANCE = 4
const SLASH_TIME = 0.617
const POKE_TIMES = { 1.983, 2.233, 2.483, 2.733, 2.967 }
const RETURN_TIME = 3.183

const Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    const timeManager = params.TimeManager
    const vfxMaid = params.VFXMaid

    const rootPart = unit.HumanoidRootPart :: BasePart
    const homeCFrame = rootPart.CFrame

    const function emitAtRoot(template: PVInstance)
        SkillVFXUtils:Emit(params, template, rootPart.CFrame)
    end

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill3, Enum.AnimationPriority.Action, false))

    const events = {
        {
            Time = TELEPORT_TIME,
            action = function()
                const landing = SkillVFXUtils:GetLandingCFrame(params, unit, homeCFrame, TELEPORT_DISTANCE)
                SkillVFXUtils:Blink(params, rootPart, effects.IceTp, landing)
            end
        },

        {
            Time = SLASH_TIME,
            action = function()
                emitAtRoot(effects.Slash)
            end
        },

        {
            Time = RETURN_TIME,
            action = function()
                SkillVFXUtils:Blink(params, rootPart, effects.IceTp, homeCFrame)
            end
        }
    }

    for _, pokeTime in POKE_TIMES do
        table.insert(events, {
            Time = pokeTime,
            action = function()
                emitAtRoot(effects.Poke)
            end
        })
    end

    vfxMaid:Add(Timeline.Play(timeManager, events))
    timeManager.task.wait(Timeline.GetLength(events))
end

return Skill
