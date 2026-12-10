local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local CIRCLE_DROP = 1.35
local SHARD_ROTATION = CFrame.Angles(0, math.rad(90), math.rad(90))
local SHARD_START_SIZE = Vector3.new(0.1, 0.1, 0.1)
local SHARD_SIZE = Vector3.new(1.244, 5.345, 1.152)
local SHARD_FORM_TIME = 0.9
local SHARD_FLIGHT_TIME = 0.33
local SPIKE_LINE_AHEAD = 15

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local particles = timeManager:GetParticles()
    local vfxMaid = params.VFXMaid

    local rootPart = unit.PrimaryPart :: BasePart
    local unitCFrame = params.UnitCFrame
    local facing = unitCFrame.LookVector
    local right = unitCFrame.RightVector
    local range = (params.UnitStats or {}).Range or 20
    local attack = meshes.Attack2

    SkillVFXUtils:PlaySound(params, sounds, rootPart)
    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Attack2, Enum.AnimationPriority.Action3, false))

    timeManager:Wait(0.7)
    local circle = attack.EruptCIrcle
    SkillVFXUtils:Emit(params, circle, circle.CFrame.Rotation + unitCFrame.Position - Vector3.new(0, CIRCLE_DROP, 0))

    timeManager:Wait(0.5)
    SkillVFXUtils:EmitOn(params, attack.Icehands, unit["Left Arm"])
    SkillVFXUtils:EmitOn(params, attack.Icehands, unit["Right Arm"])

    timeManager:Wait(0.2)
    local charge = SkillVFXUtils:Spawn(
        params,
        attack.bazooaforming,
        unitCFrame + facing * 0.4 + right + Vector3.new(0, 0.5, 0)
    ) :: BasePart

    timeManager:Wait(0.5)
    local shard = SkillVFXUtils:Spawn(params, attack.Iceshards, charge.CFrame * SHARD_ROTATION) :: BasePart
    shard.Size = SHARD_START_SIZE
    SkillVFXUtils:Tween(
        params,
        shard,
        SHARD_FORM_TIME,
        { Size = SHARD_SIZE },
        Enum.EasingStyle.Back,
        Enum.EasingDirection.In
    )
    particles:AbsoluteDisable(charge)

    timeManager:Wait(0.5)
    SkillVFXUtils:Emit(
        params,
        attack.IcespikeLine,
        unitCFrame + facing * SPIKE_LINE_AHEAD + right * 0.5 - Vector3.new(0, 1, 0)
    )
    particles:AbsoluteDisable(shard)
    SkillVFXUtils:Tween(params, shard, SHARD_FLIGHT_TIME, {
        CFrame = shard.CFrame + facing * range,
        Size = shard.Size * 2
    })

    timeManager:Wait(SHARD_FLIGHT_TIME)
    particles:AbsoluteEmit(shard)
    shard.Transparency = 1
end

return Skill
