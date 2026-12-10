--[[

Skill1

RukiaEVO's basic attack, ported from the base Rukia's Skill1. An ice orb gathers on her
left hand, then she throws it at the target, where it bursts.

--]]

const SkillVFXUtils = require("@game/ReplicatedStorage/Shared/SkillVFXUtils")
const Timeline = require("@game/ReplicatedStorage/Shared/Timeline")
const Types = require("@game/ReplicatedStorage/Shared/Types")

const effects = script:WaitForChild("Meshes"):WaitForChild("atk1")
const sounds = script:WaitForChild("Sounds")
const animations = script:WaitForChild("Animations")

const ORB_TIME = 0.5
const THROW_TIME = 1.25
const THROW_DURATION = 0.2

const Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    const timeManager = params.TimeManager
    const particles = timeManager:GetParticles()
    const vfxMaid = params.VFXMaid

    const rootPart = unit.HumanoidRootPart :: BasePart
    const leftArm = (unit:FindFirstChild("Left Arm") or rootPart) :: BasePart

    const function emitWithPartAt(template: Model, partCFrame: CFrame)
        const part = template:FindFirstChild("part") :: BasePart
        SkillVFXUtils:Emit(params, template, partCFrame * part.CFrame:ToObjectSpace(template:GetPivot()))
    end

    SkillVFXUtils:PlaySound(params, sounds, rootPart)
    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Animation, Enum.AnimationPriority.Action3, false))

    local orb: BasePart
    local orbWeld: Weld

    const events = {
        {
            Time = 0,
            action = function()
                emitWithPartAt(effects.Model, params.UnitCFrame)
            end
        },

        {
            Time = ORB_TIME,
            action = function()
                orb = SkillVFXUtils:Spawn(params, effects.number3, leftArm.CFrame) :: BasePart
                orb.Anchored = false
                orb.Massless = true

                orbWeld = Instance.new("Weld")
                orbWeld.Part0 = leftArm
                orbWeld.Part1 = orb
                orbWeld.Parent = orb

                particles:AbsoluteEnable(orb)
                particles:AbsoluteEmit(orb:FindFirstChild("vcacac"))
            end
        },

        {
            Time = THROW_TIME,
            action = function()
                emitWithPartAt(effects.atk, params.UnitCFrame)

                orbWeld:Destroy()
                orb.Anchored = true
                SkillVFXUtils:Tween(
                    params,
                    orb,
                    THROW_DURATION,
                    { CFrame = params.TargetCFrame },
                    Enum.EasingStyle.Quad
                )
            end
        },

        {
            Time = THROW_TIME + THROW_DURATION,
            action = function()
                particles:AbsoluteDisable(orb)
                SkillVFXUtils:Emit(params, effects.aa, orb.CFrame)
            end
        }
    }

    vfxMaid:Add(Timeline.Play(timeManager, events))
    timeManager.task.wait(Timeline.GetLength(events))
end

return Skill
