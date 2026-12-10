local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local OFFSET_Y = 0.25 -- studs above his root, where the effects were built
local FIREFLY_COUNT = 5
local LAUNCH_GAP = 0.08
local FLIGHT_TIME = 0.55
local LAUNCH_AHEAD = 0.5
local LAUNCH_SPREAD = 0.6
local LANDING_RADIUS = 5
local LANDING_DROP = 1
local ARC_WIDTH = 9
local ARC_HEIGHT = 5

local function cubicBezier(alpha: number, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3): (Vector3, Vector3)
    local inverse = 1 - alpha
    local position = inverse ^ 3 * p0 + 3 * inverse ^ 2 * alpha * p1 + 3 * inverse * alpha ^ 2 * p2 + alpha ^ 3 * p3
    local tangent = 3 * inverse ^ 2 * (p1 - p0) + 6 * inverse * alpha * (p2 - p1) + 3 * alpha ^ 2 * (p3 - p2)
    return position, tangent
end

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local targetPosition = params.TargetCFrame.Position
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart
    local lift = Vector3.new(0, OFFSET_Y, 0)
    local rng = Random.new()

    SkillVFXUtils:PlaySound(params, sounds, rootPart)

    local function scatter(amount: number): number
        return rng:NextNumber(-amount, amount)
    end

    -- `side` runs from -1 for the leftmost firefly to 1 for the rightmost
    local function launchFirefly(side: number)
        local rootCFrame = rootPart.CFrame
        local right = rootCFrame.RightVector

        local from = rootCFrame.Position
            + rootCFrame.LookVector * LAUNCH_AHEAD
            + right * (side * LAUNCH_SPREAD)
            + Vector3.new(0, scatter(0.1), 0)
            + lift
        local landing = targetPosition
            + Vector3.new(scatter(LANDING_RADIUS), -LANDING_DROP, scatter(LANDING_RADIUS))
            + lift
        local swingOut = from:Lerp(landing, 0.25) + right * (side * ARC_WIDTH) + Vector3.new(0, ARC_HEIGHT, 0)
        local swingIn = from:Lerp(landing, 0.7)
            + right * (side * ARC_WIDTH * 0.35)
            + Vector3.new(0, ARC_HEIGHT * 0.45, 0)
        local tumble = CFrame.Angles(math.rad(scatter(6)), math.rad(scatter(10)), math.rad(scatter(180)))

        local firefly = SkillVFXUtils:Emit(params, meshes.Firefly, CFrame.lookAt(from, swingOut) * tumble)
        SkillVFXUtils:Animate(params, FLIGHT_TIME, function(alpha)
            local position, tangent = cubicBezier(alpha ^ 1.5, from, swingOut, swingIn, landing)
            firefly:PivotTo(CFrame.lookAt(position, position + tangent) * tumble)
            if alpha < 1 then
                return
            end

            firefly:Destroy()
            SkillVFXUtils:Emit(params, meshes.Impact, CFrame.new(landing))
        end)
    end

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false))

    task.wait(0.5)
    SkillVFXUtils:Emit(params, meshes.Shoot, rootPart:GetPivot() + lift)

    for index = 1, FIREFLY_COUNT do
        launchFirefly(if FIREFLY_COUNT > 1 then (index - 1) / (FIREFLY_COUNT - 1) * 2 - 1 else 0)
        if index < FIREFLY_COUNT then
            task.wait(LAUNCH_GAP)
        end
    end
    task.wait(FLIGHT_TIME)
end

return Skill
