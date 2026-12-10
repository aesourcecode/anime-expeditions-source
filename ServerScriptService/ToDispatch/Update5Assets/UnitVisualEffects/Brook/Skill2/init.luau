local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))
local Timeline = require(Shared:WaitForChild("Timeline"))

local ORBS_PER_STRUM = 3
-- Each orb floats to a random spot in this box around his root (right, up, forward)
local HOME_MIN = Vector3.new(-6, 2, 2)
local HOME_MAX = Vector3.new(6, 7, 6)
local MIN_GAP = 3 -- studs between two orbs' spots
local PLACEMENT_TRIES = 10
local SETTLE_TIME = 0.3 -- from the spawn point out to its spot
local BOB_SPEED = 2.5
local BOB_SIZE = Vector3.new(1.2, 0.8, 1.2)
-- At LAUNCH_TIME every orb arcs onto the target, and they burst together FLIGHT_TIME
-- later
local LAUNCH_TIME = 1.2
local FLIGHT_TIME = 0.45
local LANDING_SPREAD = 2 -- studs around the target, on X and Z
local MIN_ARC_HEIGHT, MAX_ARC_HEIGHT = 1, 15
local MAX_ARC_SWAY = 4 -- studs to either side of the straight line
local OFFSET_Y = -1.5 -- below the target's point, where the orbs land and the explosion goes

local UP = Vector3.new(0, 1, 0)
local FLAT = Vector3.new(1, 0, 1)

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local particles = timeManager:GetParticles()
    local targetPosition = params.TargetCFrame.Position
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart
    local rng = Random.new()

    -- Where the orbs come out of, relative to his root
    local spawnPoint = meshes.SpawnPoint
    local spawnOffset = spawnPoint.Root.CFrame:ToObjectSpace(spawnPoint.fromHere.CFrame)

    SkillVFXUtils:PlaySound(params, sounds, rootPart)

    local orbs = {}

    -- A random spot in the box, retried so it isn't on top of another orb's
    local function pickHome(): Vector3
        local home
        for _ = 1, PLACEMENT_TRIES do
            local offset = Vector3.new(
                rng:NextNumber(HOME_MIN.X, HOME_MAX.X),
                rng:NextNumber(HOME_MIN.Y, HOME_MAX.Y),
                rng:NextNumber(HOME_MIN.Z, HOME_MAX.Z)
            )
            home = rootPart.CFrame:PointToWorldSpace(offset)

            local clear = true
            for _, entry in orbs do
                if (entry.home - home).Magnitude < MIN_GAP then
                    clear = false
                    break
                end
            end
            if clear then
                break
            end
        end
        return home
    end

    local function spawnOrbs()
        local source = (rootPart.CFrame * spawnOffset).Position

        for _ = 1, ORBS_PER_STRUM do
            local home = pickHome()
            local orb = SkillVFXUtils:Spawn(params, meshes.Orb, CFrame.new(source))
            particles:AbsoluteEnable(orb)
            table.insert(orbs, {
                orb = orb,
                source = source,
                home = home,
                seed = rng:NextNumber(-1000, 1000),
                spawnTime = timeManager.Time
            })
        end
    end

    -- Eases each orb out to its spot, then keeps it drifting there until the launch
    local bob = RunService.Heartbeat:Connect(function()
        local now = timeManager.Time
        local t = now * BOB_SPEED
        for _, entry in orbs do
            local settle = math.clamp((now - entry.spawnTime) / SETTLE_TIME, 0, 1)
            local eased = 1 - (1 - settle) ^ 2
            local drift = Vector3.new(
                math.noise(entry.seed, t, 0),
                math.noise(0, entry.seed, t),
                math.noise(t, 0, entry.seed)
            ) * BOB_SIZE
            entry.orb:PivotTo(CFrame.new(entry.source:Lerp(entry.home, eased) + drift * eased))
        end
    end)
    vfxMaid:Add(bob)

    -- Arcs an orb onto a random spot around the target, high and off to one side
    local function launchOrb(orb: PVInstance)
        local startPosition = orb:GetPivot().Position
        local landing = Vector3.new(
            targetPosition.X + rng:NextNumber(-LANDING_SPREAD, LANDING_SPREAD),
            targetPosition.Y + OFFSET_Y,
            targetPosition.Z + rng:NextNumber(-LANDING_SPREAD, LANDING_SPREAD)
        )

        local flat = (landing - startPosition) * FLAT
        local side = if flat.Magnitude > 0.001 then flat.Unit:Cross(UP) else Vector3.new(1, 0, 0)
        local bend = startPosition:Lerp(landing, rng:NextNumber(0.3, 0.7))
            + UP * rng:NextNumber(MIN_ARC_HEIGHT, MAX_ARC_HEIGHT)
            + side * rng:NextNumber(-MAX_ARC_SWAY, MAX_ARC_SWAY)

        SkillVFXUtils:Animate(params, FLIGHT_TIME, function(alpha)
            local position = SkillVFXUtils:QuadraticBezier(alpha, startPosition, bend, landing)
            orb:PivotTo(CFrame.new(position))
            if alpha < 1 then
                return
            end

            orb:Destroy()
        end)
    end

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill2, Enum.AnimationPriority.Action, false))

    local events = {
        {
            Time = 0.283,
            action = function()
                SkillVFXUtils:Emit(params, meshes.Strum, rootPart.CFrame)
                spawnOrbs()
            end
        },

        {
            Time = 0.7,
            action = function()
                SkillVFXUtils:Emit(params, meshes.Strum, rootPart.CFrame)
                spawnOrbs()
            end
        },

        {
            Time = LAUNCH_TIME,
            action = function()
                SkillVFXUtils:Emit(params, meshes.Last, rootPart.CFrame)

                bob:Disconnect()
                for _, entry in orbs do
                    launchOrb(entry.orb)
                end
            end
        },

        {
            Time = LAUNCH_TIME + FLIGHT_TIME,
            action = function()
                SkillVFXUtils:Emit(params, meshes.Explosion, CFrame.new(targetPosition + Vector3.new(0, OFFSET_Y, 0)))
            end
        }
    }

    vfxMaid:Add(Timeline.Play(timeManager, events))
    task.wait(Timeline.GetLength(events))
end

return Skill
