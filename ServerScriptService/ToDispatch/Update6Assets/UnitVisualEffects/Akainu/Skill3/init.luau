local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local animations = script:WaitForChild("Animations")

local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))
local Types = require(Shared:WaitForChild("Types"))

local HAND_BELOW_ARM = 1
local FLIGHT_TIME = 0.8
local LANDING_RADIUS = 4
local LANDING_DROP = 1.5
local ARC_HEIGHT = 60
local ARC_SWAY = 2

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart
    local rightArm = unit["Right Arm"] :: BasePart
    local leftArm = unit["Left Arm"] :: BasePart
    local rng = Random.new()

    local targetPositions = { params.TargetCFrame.Position }
    for _, extraTargetCFrame in params.ExtraTargetCFrames or {} do
        table.insert(targetPositions, extraTargetCFrame.Position)
    end

    local function scatter(amount: number): number
        return rng:NextNumber(-amount, amount)
    end

    local function launchLavaBall(from: Vector3, targetPosition: Vector3)
        local landing = targetPosition + Vector3.new(scatter(LANDING_RADIUS), -LANDING_DROP, scatter(LANDING_RADIUS))
        local arcControl = landing + Vector3.new(scatter(ARC_SWAY), ARC_HEIGHT, scatter(ARC_SWAY))

        local lavaBall = SkillVFXUtils:Emit(params, meshes.LavaBall, CFrame.new(from))
        timeManager:GetParticles():AbsoluteEnable(lavaBall)

        SkillVFXUtils:Animate(params, FLIGHT_TIME, function(alpha)
            local position, heading = SkillVFXUtils:QuadraticBezier(alpha, from, arcControl, landing)
            lavaBall:PivotTo(CFrame.lookAt(position, position + heading))
            if alpha < 1 then
                return
            end

            lavaBall:Destroy()
            SkillVFXUtils:Emit(params, meshes.Impact, CFrame.new(landing) * rootPart.CFrame.Rotation)
        end)
    end

    local function throwLavaBalls(arm: BasePart, armFlash: PVInstance)
        local hand = arm.CFrame * CFrame.new(0, -HAND_BELOW_ARM, 0)
        SkillVFXUtils:Emit(params, armFlash, hand)

        for _, targetPosition in targetPositions do
            launchLavaBall(hand.Position, targetPosition)
        end
    end

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill3, Enum.AnimationPriority.Action, false))

    task.wait(0.833)
    throwLavaBalls(rightArm, meshes.ArmR)

    task.wait(0.117)
    throwLavaBalls(leftArm, meshes.ArmL)

    task.wait(0.133)
    throwLavaBalls(rightArm, meshes.ArmR)

    task.wait(0.134)
    throwLavaBalls(leftArm, meshes.ArmL)

    task.wait(0.233)
    throwLavaBalls(rightArm, meshes.ArmR)

    task.wait(FLIGHT_TIME)
end

return Skill
