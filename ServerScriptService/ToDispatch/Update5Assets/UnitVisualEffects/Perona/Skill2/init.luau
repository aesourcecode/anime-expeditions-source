local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))
local Timeline = require(Shared:WaitForChild("Timeline"))

local GHOST_COUNT = 15
local MAX_LAUNCH_ANGLE = math.rad(110) -- from straight up, so a few launch slightly downward
local MIN_BEND, MAX_BEND = 4, 8 -- how far out along its launch direction each arc bends
local MIN_SPREAD, MAX_SPREAD = 8, 16 -- studs from her where each ghost lands
local MIN_FLIGHT, MAX_FLIGHT = 0.5, 0.9
local FALLBACK_OFFSET_Y = -1.5 -- below her root, for a landing with no ground found under it
local LAUNCH_TILT = math.rad(25) -- extra nose-up at launch, gone by the landing
-- Each ghost pops in from almost nothing to a slightly random size
local GROW_TIME = 0.2
local GROW_FROM = 0.01
local MIN_SIZE, MAX_SIZE = 0.95, 1.05
local FLIGHT_ROTATION = CFrame.Angles(0, math.pi, 0) -- how the ghost mesh sits on its pivot

local FLAT = Vector3.new(1, 0, 1)

-- The ghosts are moved by hand, so none of their parts may fall
local function anchor(effect: Instance)
    if effect:IsA("BasePart") then
        effect.Anchored = true
    end
    for _, part in effect:GetDescendants() do
        if part:IsA("BasePart") then
            part.Anchored = true
        end
    end
end

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local particles = timeManager:GetParticles()
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart
    local floorY = params.UnitCFrame.Y + FALLBACK_OFFSET_Y

    SkillVFXUtils:PlaySound(params, sounds, rootPart)

    -- Throws a ghost up and out in a random direction, to burst where it comes down
    local function launchGhost(startPosition: Vector3, rng: Random)
        -- Even over the sphere's cap, down to MAX_LAUNCH_ANGLE from straight up
        local height = rng:NextNumber(math.cos(MAX_LAUNCH_ANGLE), 1)
        local around = rng:NextNumber(0, math.pi * 2)
        local ring = math.sqrt(1 - height ^ 2)
        local direction = Vector3.new(ring * math.cos(around), height, ring * math.sin(around))

        local bend = startPosition + direction * rng:NextNumber(MIN_BEND, MAX_BEND)
        local landing = Vector3.new(startPosition.X, floorY, startPosition.Z)
            + direction * FLAT * rng:NextNumber(MIN_SPREAD, MAX_SPREAD)
        landing = SkillVFXUtils:GetGroundBelow(params, unit, landing) or landing
        local flightTime = rng:NextNumber(MIN_FLIGHT, MAX_FLIGHT)
        local size = rng:NextNumber(MIN_SIZE, MAX_SIZE)

        -- Straight up has no heading, so it takes hers
        local heading = direction * FLAT
        if heading.Magnitude < 0.001 then
            heading = rootPart.CFrame.LookVector * FLAT
        end

        local ghost = SkillVFXUtils:Spawn(params, meshes.Ghost, CFrame.new(startPosition))
        anchor(ghost)
        particles:AbsoluteEnable(ghost)

        SkillVFXUtils:Animate(params, flightTime, function(alpha)
            if ghost:IsA("Model") then
                local grow = TweenService:GetValue(
                    math.min(alpha * flightTime / GROW_TIME, 1),
                    Enum.EasingStyle.Back,
                    Enum.EasingDirection.Out
                )
                ghost:ScaleTo(GROW_FROM + (size - GROW_FROM) * grow)
            end

            local position, tangent = SkillVFXUtils:QuadraticBezier(alpha, startPosition, bend, landing)
            local pitch = math.atan2(tangent.Y, (tangent * FLAT).Magnitude) + LAUNCH_TILT * (1 - alpha)
            ghost:PivotTo(
                CFrame.lookAt(position, position + heading)
                    * CFrame.Angles(math.min(pitch, math.pi / 2), 0, 0)
                    * FLIGHT_ROTATION
            )
            if alpha < 1 then
                return
            end

            ghost:Destroy()
            SkillVFXUtils:Emit(params, meshes.Explosion, CFrame.new(landing))
        end)
    end

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill2, Enum.AnimationPriority.Action, false))

    local events = {
        {
            Time = 0.283,
            action = function()
                SkillVFXUtils:Emit(params, meshes.Jump, rootPart.CFrame)
            end
        },

        {
            Time = 1.217,
            action = function()
                SkillVFXUtils:Emit(params, meshes.ExplosionSpawn, rootPart.CFrame)

                local rng = Random.new()
                local startPosition = rootPart.Position
                for _ = 1, GHOST_COUNT do
                    launchGhost(startPosition, rng)
                end
            end
        },

        {
            Time = 2.183,
            action = function()
                SkillVFXUtils:Emit(params, meshes.Landing, rootPart.CFrame)
            end
        }
    }

    vfxMaid:Add(Timeline.Play(timeManager, events))
    task.wait(Timeline.GetLength(events))
end

return Skill
