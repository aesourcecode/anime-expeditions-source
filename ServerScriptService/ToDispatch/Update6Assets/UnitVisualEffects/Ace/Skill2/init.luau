local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local CHARGE_ON_ARM = CFrame.new(0, -0.8, 0) * CFrame.Angles(math.rad(145.227), 0, math.rad(75.139))
local FLAME_ON_ARM = CFrame.new(0, -0.6, 0)
local FIREBALL_START = CFrame.new(-0.694, -0.158, -2.571)
local FIREBALL_SPEED = 80
local ARC_HEIGHT = 0.8
local EXPLOSION_DROP = 1.5

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart
    local rightArm = unit["Right Arm"] :: BasePart
    local unitCFrame = params.UnitCFrame
    local targetCFrame = params.TargetCFrame

    local function weldToArm(effect: Instance)
        local root = effect:FindFirstChild("Root") :: BasePart
        local weld = Instance.new("WeldConstraint")
        weld.Part0 = rightArm
        weld.Part1 = root
        weld.Parent = root
    end

    SkillVFXUtils:PlaySound(params, sounds, rootPart)
    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Animation, Enum.AnimationPriority.Action, false))

    weldToArm(SkillVFXUtils:Spawn(params, meshes.Upstartup, rightArm.CFrame * CHARGE_ON_ARM))

    task.wait(0.433)
    SkillVFXUtils:Emit(params, meshes.Impactspawn, unitCFrame)
    weldToArm(SkillVFXUtils:Emit(params, meshes.Staticexisting, rightArm.CFrame * FLAME_ON_ARM))

    task.wait(0.584)
    SkillVFXUtils:Emit(params, meshes.Fulllaunchimpact, unitCFrame)

    local from = (unitCFrame * FIREBALL_START).Position
    local landing = targetCFrame.Position
    local arcControl = from:Lerp(landing, 0.5) + Vector3.new(0, ARC_HEIGHT, 0)

    local fireball = SkillVFXUtils:Emit(params, meshes.StaticexistingEnable, unitCFrame * FIREBALL_START)
    timeManager:GetParticles():AbsoluteEnable(fireball)

    SkillVFXUtils:Animate(params, (landing - from).Magnitude / FIREBALL_SPEED, function(alpha)
        local position, heading = SkillVFXUtils:QuadraticBezier(alpha, from, arcControl, landing)
        fireball:PivotTo(CFrame.lookAt(position, position + heading))
        if alpha < 1 then
            return
        end

        fireball:Destroy()
        SkillVFXUtils:Emit(params, meshes.Boom, targetCFrame * CFrame.new(0, -EXPLOSION_DROP, 0))
    end)
end

return Skill
