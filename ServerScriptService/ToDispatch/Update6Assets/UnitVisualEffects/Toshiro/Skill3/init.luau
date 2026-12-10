const SkillVFXUtils = require("@game/ReplicatedStorage/Shared/SkillVFXUtils")
const Timeline = require("@game/ReplicatedStorage/Shared/Timeline")
const Types = require("@game/ReplicatedStorage/Shared/Types")

const effects = script:WaitForChild("Meshes")
const animations = script:WaitForChild("Animations")

const AURA_TIME = 0.35
const PIECE_TIMES = { Bottom = 1.817, Middle = 2.267, Top = 2.7 }
const END_TIME = 3.367
const CLEAR_TIME = END_TIME + 0.7

const GROUND_OFFSET = CFrame.new(0, -1.5, 0)

const Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    const timeManager = params.TimeManager
    const vfxMaid = params.VFXMaid

    const rootPart = unit.HumanoidRootPart :: BasePart
    const groundCFrame = params.TargetCFrame * GROUND_OFFSET

    vfxMaid:GiveTasks(
        timeManager:PlayAnimation(unit, animations.UnitMove3, Enum.AnimationPriority.Action, false),
        timeManager:PlayAnimation(unit, animations.WingsMove3, Enum.AnimationPriority.Action, false),
        timeManager:PlayAnimation(unit, animations.TailMove3, Enum.AnimationPriority.Action, false)
    )

    const pieces: { PVInstance } = {}

    const events = {
        {
            Time = AURA_TIME,
            action = function()
                SkillVFXUtils:Emit(params, effects.Aura, rootPart.CFrame)
            end
        },

        {
            Time = END_TIME,
            action = function()
                SkillVFXUtils:Emit(params, effects.End, groundCFrame)
            end
        },

        {
            Time = CLEAR_TIME,
            action = function()
                for _, piece in pieces do
                    piece:Destroy()
                end
            end
        }
    }

    for pieceName, pieceTime in PIECE_TIMES do
        table.insert(events, {
            Time = pieceTime,
            action = function()
                table.insert(pieces, SkillVFXUtils:Emit(params, effects[pieceName], groundCFrame))
            end
        })
    end

    vfxMaid:Add(Timeline.Play(timeManager, events))
    timeManager.task.wait(Timeline.GetLength(events))
end

return Skill
