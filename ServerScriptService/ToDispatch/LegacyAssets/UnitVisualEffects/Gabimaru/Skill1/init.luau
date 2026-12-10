local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local ROCK_SPREAD = 5
local ROCK_REACH = 0.95
local HOVER_TIME = 0.4
local THROW_AFTER = 0.85
local THROW_TIME = 0.3
local HIT_AFTER = 0.25
local KICK_AFTER = 0.8

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local particles = timeManager:GetParticles()
    local vfxMaid = params.VFXMaid

    local rootPart = unit.PrimaryPart :: BasePart
    local unitCFrame = params.UnitCFrame
    local range = (params.UnitStats or {}).Range or 20
    local rng = Random.new()

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Attack1, Enum.AnimationPriority.Action3, false))
    SkillVFXUtils:PlaySound(params, sounds, rootPart)

    -- `slot` is -1, 0 or 1: his left, the middle and his right
    local function throwRock(slot: number)
        local rock =
            SkillVFXUtils:Spawn(params, meshes.Firerock, unit["Right Arm"].CFrame * CFrame.new(0, -0.6, 0)) :: BasePart
        local hover = unitCFrame * CFrame.new(slot, rng:NextInteger(-5, 5) / 10, -2)
        local landing = unitCFrame * CFrame.new(slot * ROCK_SPREAD, 0, -range * ROCK_REACH)
        SkillVFXUtils:Tween(
            params,
            rock,
            HOVER_TIME,
            { CFrame = hover },
            Enum.EasingStyle.Sine,
            Enum.EasingDirection.In
        )

        vfxMaid:Add(task.spawn(function()
            timeManager:Wait(THROW_AFTER)
            SkillVFXUtils:Tween(
                params,
                rock,
                THROW_TIME,
                { CFrame = landing },
                Enum.EasingStyle.Sine,
                Enum.EasingDirection.In
            )

            timeManager:Wait(HIT_AFTER)
            SkillVFXUtils:Emit(params, meshes.Hit, landing)
            particles:AbsoluteDisable(rock)
            rock.Transparency = 1
        end))
    end

    timeManager:Wait(0.1)
    for slot = -1, 1 do
        throwRock(slot)
    end

    timeManager:Wait(KICK_AFTER)
    SkillVFXUtils:Emit(params, meshes.Kick, unitCFrame)
    timeManager:Wait(THROW_AFTER + HIT_AFTER - KICK_AFTER)
end

return Skill
