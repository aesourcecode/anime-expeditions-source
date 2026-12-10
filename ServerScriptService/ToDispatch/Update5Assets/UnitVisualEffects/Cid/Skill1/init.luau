local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local LEAP_TIME = 0.8
local LEAP_HEIGHT = 8 -- studs the middle of the arc is raised
local STAND_OFF = 4 -- studs short of the target, along his leap

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart
    local startCFrame = rootPart.CFrame

    SkillVFXUtils:PlaySound(params, sounds, rootPart)
    -- The leap only returns home at the very end
    SkillVFXUtils:ReturnHomeOnCut(params, unit)

    local function emitAtRoot(effect: PVInstance)
        SkillVFXUtils:Emit(params, effect, rootPart:GetPivot())
    end

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false))

    task.wait(0.35)
    emitAtRoot(meshes.Charge)

    task.wait(1.15)
    local from = startCFrame.Position
    local to = SkillVFXUtils:GetLandingCFrame(params, unit, startCFrame, STAND_OFF).Position
    local apex = from:Lerp(to, 0.5) + Vector3.new(0, LEAP_HEIGHT, 0)
    SkillVFXUtils:Animate(params, LEAP_TIME, function(alpha)
        -- Eased out, so he shoots off and settles into the landing
        local position = SkillVFXUtils:QuadraticBezier(1 - (1 - alpha) ^ 3, from, apex, to)
        rootPart.CFrame = CFrame.new(position) * startCFrame.Rotation
    end)

    task.wait(0.75)
    emitAtRoot(meshes["Floor Expl"])

    task.wait(1)
    rootPart.CFrame = startCFrame
end

return Skill
