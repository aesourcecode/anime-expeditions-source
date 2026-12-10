local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local OFFSET_Y = 0.25 -- studs above his root, where the effects were built
local DASH_TIME = 0.2
local STAND_OFF = 3 -- studs short of the target, along his dash

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart
    local startCFrame = rootPart.CFrame

    SkillVFXUtils:PlaySound(params, sounds, rootPart)
    -- The dash only returns home at the very end
    SkillVFXUtils:ReturnHomeOnCut(params, unit)

    local function emitAtRoot(effect: PVInstance)
        SkillVFXUtils:Emit(params, effect, rootPart:GetPivot() + Vector3.new(0, OFFSET_Y, 0))
    end

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false))

    task.wait(0.55)
    emitAtRoot(meshes.Floor)
    SkillVFXUtils:Dash(
        params,
        rootPart,
        SkillVFXUtils:GetLandingCFrame(params, unit, startCFrame, STAND_OFF),
        DASH_TIME
    )

    task.wait(0.25)
    emitAtRoot(meshes.Slash)

    task.wait(0.7)
    rootPart.CFrame = startCFrame
end

return Skill
