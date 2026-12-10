--[[

Skill2

RukiaEVO blinks back from the target, raises an ice spawn behind her and fires a volley of
shards that arc into the ground around the target, then blinks home.

--]]

const SkillVFXUtils = require("@game/ReplicatedStorage/Shared/SkillVFXUtils")
const Timeline = require("@game/ReplicatedStorage/Shared/Timeline")
const Types = require("@game/ReplicatedStorage/Shared/Types")

const effects = script:WaitForChild("Meshes")
const animations = script:WaitForChild("Animations")

const TELEPORT_TIME = 0.167
const TELEPORT_DISTANCE = 15
const SPAWN_TIME = 1
const RETURN_TIME = 2.25

const SHARD_COUNT = 16
const SHARD_INTERVAL = 0.06
const SHARD_FLIGHT = 0.4
const SHARD_SPREAD = 3
const SHARD_DROP = 1.5
const MIN_BEND, MAX_BEND = 0.2, 0.5
const MIN_LIFT, MAX_LIFT = 1, 5
const MAX_SWAY = 6

const FLAT = Vector3.new(1, 0, 1)

const Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    const timeManager = params.TimeManager
    const particles = timeManager:GetParticles()
    const vfxMaid = params.VFXMaid

    const rootPart = unit.HumanoidRootPart :: BasePart
    const homeCFrame = rootPart.CFrame
    const targetPosition = params.TargetCFrame.Position

    const spawnTemplate = effects.Spawn :: Model
    const spawnPoint = spawnTemplate:FindFirstChild("SpawnPoint") :: BasePart
    const spawnOffset = spawnTemplate:GetPivot():ToObjectSpace(spawnPoint.CFrame)
    const rng = Random.new()

    const function fireShard()
        const firePosition = (rootPart.CFrame * spawnOffset).Position
        const landing = targetPosition
            + Vector3.new(
                rng:NextNumber(-SHARD_SPREAD, SHARD_SPREAD),
                -SHARD_DROP,
                rng:NextNumber(-SHARD_SPREAD, SHARD_SPREAD)
            )

        const flat = (landing - firePosition) * FLAT
        const side = if flat.Magnitude > 0.001 then flat.Unit:Cross(Vector3.yAxis) else Vector3.xAxis
        const bend = firePosition:Lerp(landing, rng:NextNumber(MIN_BEND, MAX_BEND))
            + Vector3.new(0, rng:NextNumber(MIN_LIFT, MAX_LIFT), 0)
            + side * rng:NextNumber(-MAX_SWAY, MAX_SWAY)

        const shard = SkillVFXUtils:Spawn(params, effects.Shard, CFrame.lookAt(firePosition, bend))
        particles:AbsoluteEnable(shard)
        particles:AbsoluteEmit(shard)

        SkillVFXUtils:Animate(params, SHARD_FLIGHT, function(alpha)
            const position, tangent = SkillVFXUtils:QuadraticBezier(alpha, firePosition, bend, landing)
            shard:PivotTo(CFrame.lookAt(position, position + tangent))
            if alpha < 1 then
                return
            end

            shard:Destroy()
            SkillVFXUtils:Emit(params, effects.Impact, CFrame.new(landing) * rootPart.CFrame.Rotation)
        end)
    end

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill2, Enum.AnimationPriority.Action, false))

    const events = {
        {
            Time = TELEPORT_TIME,
            action = function()
                const landing = SkillVFXUtils:GetLandingCFrame(params, unit, homeCFrame, TELEPORT_DISTANCE)
                SkillVFXUtils:Blink(params, rootPart, effects.IceTp, landing)
            end
        },

        {
            Time = SPAWN_TIME,
            action = function()
                SkillVFXUtils:Emit(params, effects.SpawnEmit, rootPart.CFrame * spawnOffset)
            end
        },

        {
            Time = RETURN_TIME,
            action = function()
                SkillVFXUtils:Blink(params, rootPart, effects.IceTp, homeCFrame)
            end
        }
    }

    for shard = 0, SHARD_COUNT - 1 do
        table.insert(events, { Time = SPAWN_TIME + shard * SHARD_INTERVAL, action = fireShard })
    end

    vfxMaid:Add(Timeline.Play(timeManager, events))
    timeManager.task.wait(Timeline.GetLength(events))
end

return Skill
