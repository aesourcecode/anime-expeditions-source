local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local CAST_AHEAD = 2
local CAST_LIFT = 0.35
local SPIKE_COUNT = 3
local SPIKE_GAP = 0.15
local SPIKE_SPREAD = 2
local SPIKE_SINK = 1
local SPIKE_SIZE = 0.65
local SPIKE_GROW_TIME = 0.35
local SPIKE_SHATTER_AFTER = 1

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local particles = timeManager:GetParticles()
    local vfxMaid = params.VFXMaid

    local rootPart = unit.PrimaryPart :: BasePart
    local unitCFrame = params.UnitCFrame
    local facing = unitCFrame.LookVector
    local targetPosition = params.TargetCFrame.Position
    local attack = meshes.Attack1
    local rng = Random.new()

    SkillVFXUtils:PlaySound(params, sounds, rootPart)
    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Attack1, Enum.AnimationPriority.Action3, false))

    local function raiseSpike()
        local offset = Vector3.new(
            rng:NextInteger(-SPIKE_SPREAD, SPIKE_SPREAD),
            -SPIKE_SINK,
            rng:NextInteger(-SPIKE_SPREAD, SPIKE_SPREAD)
        )

        local spike = SkillVFXUtils:Spawn(
            params,
            attack.icespik,
            CFrame.lookAt(targetPosition, targetPosition + facing) + offset
        ) :: Model
        spike:ScaleTo(rng:NextNumber(0.8, 1) * SPIKE_SIZE)

        local body = spike.input
        local fullSize = body.Size
        body.Size = Vector3.new(fullSize.X, 0.1, fullSize.Z)

        SkillVFXUtils:Tween(params, body, SPIKE_GROW_TIME, { Size = fullSize }, Enum.EasingStyle.Quart)
        particles:AbsoluteEmit(spike.IceSpike)

        vfxMaid:Add(timeManager:Delay(SPIKE_SHATTER_AFTER, function()
            particles:AbsoluteEmit(spike.IceSpikeBoom)
            body.Transparency = 1
        end))
    end

    timeManager:Wait(0.7)
    SkillVFXUtils:Emit(params, attack.Cast, unitCFrame + facing * CAST_AHEAD + Vector3.new(0, CAST_LIFT, 0))

    timeManager:Wait(1)
    SkillVFXUtils:EmitOn(params, attack.Icehands, unit["Left Arm"])
    SkillVFXUtils:EmitOn(params, attack.Icehands, unit["Right Arm"])

    timeManager:Wait(0.7)
    for index = 1, SPIKE_COUNT do
        raiseSpike()
        if index < SPIKE_COUNT then
            timeManager:Wait(SPIKE_GAP)
        end
    end
    timeManager:Wait(SPIKE_SHATTER_AFTER)
end

return Skill
