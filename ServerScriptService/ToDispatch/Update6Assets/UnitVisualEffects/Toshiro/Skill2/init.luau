const SkillVFXUtils = require("@game/ReplicatedStorage/Shared/SkillVFXUtils")
const Timeline = require("@game/ReplicatedStorage/Shared/Timeline")
const Types = require("@game/ReplicatedStorage/Shared/Types")

const effects = script:WaitForChild("Meshes")
const animations = script:WaitForChild("Animations")

const SLASH_TIMES = { 0.317, 0.617, 0.917 }
const ICE_FLIGHT = 0.3

const GROUND_OFFSET = Vector3.new(0, -1.5, 0)

const Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    const timeManager = params.TimeManager
    const particles = timeManager:GetParticles()
    const vfxMaid = params.VFXMaid

    const rootPart = unit.HumanoidRootPart :: BasePart
    const targetPosition = params.TargetCFrame.Position

    const function fireSlash(slashTemplate: Model, iceTemplate: Model)
        const slash = SkillVFXUtils:Emit(params, slashTemplate, rootPart.CFrame)
        const launchPoint = slash:FindFirstChild("LaunchPoint") :: BasePart

        const startPosition = launchPoint.Position
        const rotation = rootPart.CFrame.Rotation * iceTemplate:GetPivot().Rotation
        const startCFrame = CFrame.new(startPosition) * rotation

        SkillVFXUtils:Emit(params, effects.SpawnImpact, startCFrame)

        const ice = SkillVFXUtils:Emit(params, iceTemplate, startCFrame)
        particles:AbsoluteEnable(ice)

        SkillVFXUtils:Animate(params, ICE_FLIGHT, function(alpha)
            ice:PivotTo(CFrame.new(startPosition:Lerp(targetPosition, alpha)) * rotation)
            if alpha < 1 then
                return
            end

            ice:Destroy()
            SkillVFXUtils:Emit(
                params,
                effects.ProjectileImpact,
                CFrame.new(targetPosition + GROUND_OFFSET) * rootPart.CFrame.Rotation
            )
        end)
    end

    vfxMaid:GiveTasks(
        timeManager:PlayAnimation(unit, animations.UnitMove2, Enum.AnimationPriority.Action, false),
        timeManager:PlayAnimation(unit, animations.WingsMove2, Enum.AnimationPriority.Action, false),
        timeManager:PlayAnimation(unit, animations.TailMove2, Enum.AnimationPriority.Action, false)
    )

    const events = {}
    for index, slashTime in SLASH_TIMES do
        table.insert(events, {
            Time = slashTime,
            action = function()
                fireSlash(effects[`Slash{index}`], effects[`IceSlash{index}`])
            end
        })
    end

    vfxMaid:Add(Timeline.Play(timeManager, events))
    timeManager.task.wait(Timeline.GetLength(events))
end

return Skill
