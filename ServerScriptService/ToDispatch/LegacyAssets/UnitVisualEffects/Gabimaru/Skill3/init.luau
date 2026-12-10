local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local Utils = require(Shared:WaitForChild("Utils"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local DASH_REACH = 0.8
local DASH_TIME = 0.2
local HIT_GAPS = { 0.35, 0.35, 0.3, 0.3, 0.35, 0.35 }
local SLAM_AFTER = 1.2
local RETURN_AFTER = 1.3

local FLAT = Vector3.new(1, 0, 1)

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local particles = timeManager:GetParticles()
    local vfxMaid = params.VFXMaid

    local rootPart = unit.PrimaryPart :: BasePart
    local unitCFrame = params.UnitCFrame
    local landing = unitCFrame + (params.TargetCFrame.Position - unitCFrame.Position) * FLAT * DASH_REACH

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Attack4, Enum.AnimationPriority.Action3, false))
    SkillVFXUtils:PlaySound(params, sounds, rootPart)
    SkillVFXUtils:ReturnHomeOnCut(params, unit)

    -- These effects were built for the clock's CastVFX, which hides and anchors an
    -- effect's parts before playing it
    local function emitAtLanding(template: PVInstance)
        local effect = SkillVFXUtils:Spawn(params, template, landing)
        Utils:LockObject(effect)
        particles:AbsoluteEmit(effect)
    end

    SkillVFXUtils:Emit(params, meshes.Dash, unitCFrame)
    SkillVFXUtils:Tween(params, rootPart, DASH_TIME, { CFrame = landing }, Enum.EasingStyle.Sine)

    for _, gap in HIT_GAPS do
        timeManager:Wait(gap)
        emitAtLanding(meshes.Hit)
    end

    timeManager:Wait(SLAM_AFTER)
    emitAtLanding(meshes.Slam)

    timeManager:Wait(RETURN_AFTER)
    rootPart.CFrame = unitCFrame
end

return Skill
