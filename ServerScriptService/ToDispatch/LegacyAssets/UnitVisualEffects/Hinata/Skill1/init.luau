local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local CHARM_COUNT = 12
local SHAPE_HEIGHT = 10
local CHARM_SWING = 15
-- A charm covers 1% to 5% of its path per 60 fps frame, so most reach their corner early
local MIN_CHARM_STEP, MAX_CHARM_STEP = 0.01, 0.05
local BEAM_GROW_TIME = 1.2
local SPIN_TIME = 2.2
local SPIN_DEGREES = 2555

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local particles = timeManager:GetParticles()
    local vfxMaid = params.VFXMaid

    local rootPart = unit.PrimaryPart :: BasePart
    local targetPosition = params.TargetCFrame.Position
    local rng = Random.new()

    SkillVFXUtils:PlaySound(params, sounds, rootPart)
    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Trow, Enum.AnimationPriority.Action3, false))

    local function growBeams(corner: Attachment)
        for _, beam in corner:GetDescendants() do
            if not beam:IsA("Beam") then
                continue
            end

            -- Both ends grow to the start width, as this effect has always played
            local width = beam.Width0
            beam.Width0 = 0
            beam.Width1 = 0
            beam.Enabled = true
            SkillVFXUtils:Tween(
                params,
                beam,
                BEAM_GROW_TIME,
                { Width0 = width, Width1 = width },
                Enum.EasingStyle.Cubic,
                Enum.EasingDirection.In
            )
        end
    end

    local function throwCharm(corner: Attachment)
        local charm = SkillVFXUtils:Emit(params, meshes.Charm, unit["Right Arm"].CFrame) :: BasePart
        local from = charm.Position
        local bend = from + rootPart.CFrame.RightVector * rng:NextInteger(-CHARM_SWING, CHARM_SWING)
        local to = corner.WorldPosition
        local flightTime = 1 / (60 * rng:NextNumber(MIN_CHARM_STEP, MAX_CHARM_STEP))

        SkillVFXUtils:Animate(params, flightTime, function(alpha)
            if alpha < 1 then
                local position = SkillVFXUtils:QuadraticBezier(alpha, from, bend, to)
                charm.CFrame = CFrame.lookAt(position, corner.WorldPosition)
                return
            end

            charm.Attachment.Charm.Parent = corner
            charm:Destroy()
            growBeams(corner)
        end)
    end

    timeManager:Wait(0.7)
    local shapeCFrame = CFrame.lookAt(targetPosition, targetPosition + params.UnitCFrame.LookVector)
        + Vector3.new(0, SHAPE_HEIGHT, 0)
    local shapeModel = SkillVFXUtils:Spawn(params, meshes[" Icosahedron"], shapeCFrame)
    local shape = shapeModel:FindFirstChild(" Icosahedron") :: BasePart
    for index = 1, CHARM_COUNT do
        throwCharm(shape.Beams:FindFirstChild(tostring(index)))
    end

    timeManager:Wait(0.8)
    -- Only the emitters: each corner's beams wait for their charm
    timeManager:ToggleParticles(shape, true)
    SkillVFXUtils:Tween(
        params,
        shape,
        SPIN_TIME,
        { Orientation = shape.Orientation + Vector3.new(0, SPIN_DEGREES, 0) },
        Enum.EasingStyle.Quart,
        Enum.EasingDirection.In
    )
    SkillVFXUtils:EmitMeshParticles(params, shapeModel.Folder)

    timeManager:Wait(1.3)
    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Explosion, Enum.AnimationPriority.Action3, false))

    timeManager:Wait(0.44)
    local burst =
        SkillVFXUtils:Spawn(params, meshes.AstralBindEmit, meshes.AstralBindEmit.CFrame.Rotation + shape.Position)
    shape:Destroy()

    timeManager:Wait(0.1)
    particles:AbsoluteEmit(burst)
end

return Skill
