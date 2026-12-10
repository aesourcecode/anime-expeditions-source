local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local animations = script:WaitForChild("Animations")

local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))
local Types = require(Shared:WaitForChild("Types"))

local HAND_BELOW_ARM = 1
local LAVA_FLIGHT_TIMES = { 0.6, 0.45, 0.51 }
local LANDING_RADIUS = 3
local LANDING_DROP = 1.5
local ARC_HEIGHT = 4

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart
    local rightArm = unit["Right Arm"] :: BasePart
    local targetPosition = params.TargetCFrame.Position

    local function emitOnArm(template: PVInstance, weldPartName: string)
        local effect = SkillVFXUtils:Spawn(params, template, rootPart.CFrame)
        local weldPart = effect:FindFirstChild(weldPartName, true) :: BasePart
        effect:PivotTo(rightArm.CFrame * weldPart.CFrame:ToObjectSpace(effect:GetPivot()))

        local weld = Instance.new("WeldConstraint")
        weld.Part0 = weldPart
        weld.Part1 = rightArm
        weld.Parent = weldPart

        timeManager:GetParticles():AbsoluteEmit(effect)
    end

    local function throwLavaBall(from: Vector3, landing: Vector3, flightTime: number)
        local arcControl = from:Lerp(landing, 0.5) + Vector3.new(0, ARC_HEIGHT, 0)

        local lavaBall = SkillVFXUtils:Emit(params, meshes.LavaBall, CFrame.new(from))
        timeManager:GetParticles():AbsoluteEnable(lavaBall)

        SkillVFXUtils:Animate(params, flightTime, function(alpha)
            local position, heading = SkillVFXUtils:QuadraticBezier(alpha, from, arcControl, landing)
            lavaBall:PivotTo(CFrame.lookAt(position, position + heading))
            if alpha < 1 then
                return
            end

            lavaBall:Destroy()
            SkillVFXUtils:Emit(params, meshes.Impact, CFrame.new(landing) * rootPart.CFrame.Rotation)
        end)
    end

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill2, Enum.AnimationPriority.Action, false))

    task.wait(0.333)
    SkillVFXUtils:Emit(params, meshes.Smoke, rootPart.CFrame)

    task.wait(0.367)
    emitOnArm(meshes.ArmEnable, "Arm Weld")

    task.wait(1.45)
    emitOnArm(meshes.ArmEmit, "ArmweldImpact2")

    local hand = (rightArm.CFrame * CFrame.new(0, -HAND_BELOW_ARM, 0)).Position
    for index, flightTime in LAVA_FLIGHT_TIMES do
        local facing = rootPart.CFrame.Rotation * CFrame.Angles(0, math.rad((index - 1) * 120), 0)
        local corner = facing.LookVector * LANDING_RADIUS
        throwLavaBall(hand, targetPosition + Vector3.new(corner.X, -LANDING_DROP, corner.Z), flightTime)
    end

    task.wait(1.35)
    SkillVFXUtils:Emit(params, meshes.Smoke, rootPart.CFrame)
end

return Skill
