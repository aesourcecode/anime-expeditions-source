local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))
local Timeline = require(Shared:WaitForChild("Timeline"))

-- One per ghost, so they land one after another (in order: 1, 2, 4, 5, 3)
local FLIGHT_TIMES = { 0.3, 0.35, 0.7, 0.45, 0.6 }
-- The ghosts fan out in slices of SLICE_ANGLE degrees, starting FAN_START degrees off her
-- aim
local FAN_START = -20
local SLICE_ANGLE = 8
local MIN_REACH, MAX_REACH = 3, 15 -- studs from the spawn point
local MIN_GAP = 3 -- studs between two landings
local PLACEMENT_TRIES = 10
local ARC_HEIGHT = 4
local FALLBACK_OFFSET_Y = -1.5 -- below the target's point, for a landing with no ground found under it
-- How the ghost mesh sits on its pivot when it appears, and in flight
local SPAWN_ROTATION = CFrame.Angles(math.rad(90), 0, 0)
local FLIGHT_ROTATION = CFrame.Angles(math.rad(45), 0, 0)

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
    local targetPosition = params.TargetCFrame.Position
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart

    SkillVFXUtils:PlaySound(params, sounds, rootPart)

    -- A random spot in ghost `index`'s slice, retried so no two ghosts land on top of
    -- each other
    local function pickLanding(
        index: number,
        aim: CFrame,
        startPosition: Vector3,
        placed: { Vector3 },
        rng: Random
    ): Vector3
        local landing
        for _ = 1, PLACEMENT_TRIES do
            local angle = FAN_START + (index - 1) * SLICE_ANGLE + rng:NextNumber(0, SLICE_ANGLE)
            local direction = (aim * CFrame.Angles(0, math.rad(angle), 0)).LookVector
            local point = startPosition + direction * rng:NextNumber(MIN_REACH, MAX_REACH)
            landing = Vector3.new(point.X, targetPosition.Y + FALLBACK_OFFSET_Y, point.Z)

            local clear = true
            for _, other in placed do
                if (other - landing).Magnitude < MIN_GAP then
                    clear = false
                    break
                end
            end
            if clear then
                break
            end
        end
        return landing
    end

    -- Arcs a ghost from startPosition to landing, where it bursts
    local function launchGhost(startPosition: Vector3, landing: Vector3, flightTime: number)
        local apex = startPosition:Lerp(landing, 0.5) + Vector3.new(0, ARC_HEIGHT, 0)

        local ghost = SkillVFXUtils:Spawn(params, meshes.Ghost, CFrame.lookAt(startPosition, landing) * SPAWN_ROTATION)
        anchor(ghost)
        particles:AbsoluteEnable(ghost)

        SkillVFXUtils:Animate(params, flightTime, function(alpha)
            local position, tangent = SkillVFXUtils:QuadraticBezier(alpha, startPosition, apex, landing)
            ghost:PivotTo(CFrame.lookAt(position, position + tangent) * FLIGHT_ROTATION)
            if alpha < 1 then
                return
            end

            ghost:Destroy()
            SkillVFXUtils:Emit(params, meshes.Explosion, CFrame.new(landing))
        end)
    end

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action, false))

    local events = {
        {
            Time = 0.483,
            action = function()
                local spawn = SkillVFXUtils:Emit(params, meshes.Spawn, rootPart.CFrame)

                local spawnPoint = spawn:FindFirstChild("SpawnPoint", true) :: BasePart?
                local startPosition = if spawnPoint then spawnPoint.Position else rootPart.Position
                local aim =
                    CFrame.lookAt(startPosition, Vector3.new(targetPosition.X, startPosition.Y, targetPosition.Z))

                local rng = Random.new()
                local placed = {}
                for index, flightTime in FLIGHT_TIMES do
                    local landing = pickLanding(index, aim, startPosition, placed, rng)
                    table.insert(placed, landing)
                    launchGhost(
                        startPosition,
                        SkillVFXUtils:GetGroundBelow(params, unit, landing) or landing,
                        flightTime
                    )
                end
            end
        }
    }

    vfxMaid:Add(Timeline.Play(timeManager, events))
    task.wait(Timeline.GetLength(events))
end

return Skill
