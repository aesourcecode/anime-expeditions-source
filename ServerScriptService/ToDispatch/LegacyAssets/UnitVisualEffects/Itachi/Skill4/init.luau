local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local CHARGE_OFFSET = Vector3.new(0, -2.75, 0)
local CHARGE_STAGE_GAP = 0.6
local PILLAR_OFFSET = Vector3.new(0, -3.5, 0)
local PILLAR_AHEAD = 2
local PILLAR_TRAVEL = 35
local PILLAR_TIME = 0.8
local FLAME_WALL_OFFSET = Vector3.new(0, 3.5, 0)
local FLAME_WALL_AHEAD = 5

local FLAT = Vector3.new(1, 0, 1)

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local particles = timeManager:GetParticles()
    local vfxMaid = params.VFXMaid

    local facing = params.UnitCFrame.LookVector
    local susanoo = unit:FindFirstChild("Susanoo") or unit
    local replicaData = params.Replica and params.Replica.Data
    local isShiny = replicaData and replicaData.UnitData and replicaData.UnitData.Shiny
    local animationFolder = if isShiny then animations.Shiny else animations.Base

    vfxMaid:GiveTasks(
        timeManager:PlayAnimation(
            susanoo,
            animationFolder:FindFirstChildOfClass("Animation"),
            Enum.AnimationPriority.Action3,
            false
        )
    )
    SkillVFXUtils:PlaySound(params, sounds, unit.PrimaryPart)

    local function slideForward(effect: PVInstance, heading: Vector3)
        local start = effect:GetPivot()
        SkillVFXUtils:Animate(params, PILLAR_TIME, function(alpha)
            local eased = TweenService:GetValue(alpha, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            effect:PivotTo(start + heading * (PILLAR_TRAVEL * eased))
        end)
    end

    local charge = SkillVFXUtils:Spawn(params, meshes.AtSusanoo, susanoo:GetPivot() + CHARGE_OFFSET)
    particles:AbsoluteEmit(charge.Charge)

    timeManager:Wait(CHARGE_STAGE_GAP)
    particles:AbsoluteEmit(charge.ReadyEmit)

    timeManager:Wait(CHARGE_STAGE_GAP)
    particles:AbsoluteEmit(charge.ImpactAtSusanoo)

    local pillar = SkillVFXUtils:Emit(params, meshes.Pillar, susanoo:GetPivot() + PILLAR_OFFSET + facing * PILLAR_AHEAD)
    local heading = pillar.Bottom.CFrame.LookVector * FLAT
    slideForward(pillar, if heading.Magnitude > 0 then heading.Unit else heading)

    local flameWall = SkillVFXUtils:Spawn(
        params,
        meshes.FlameWall,
        susanoo:GetPivot() + FLAME_WALL_OFFSET + facing * FLAME_WALL_AHEAD
    )
    particles:AbsoluteEmit(flameWall.FX)
    particles:AbsoluteEmit(flameWall.Meshes)
    timeManager:Wait(1.5)
end

return Skill
