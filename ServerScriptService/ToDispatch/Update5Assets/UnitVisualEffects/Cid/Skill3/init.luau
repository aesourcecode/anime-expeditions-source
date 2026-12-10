local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local OFFSET_Y = 0.25 -- studs above his root, where the effects were built
local SHADOW_EXIT_HEIGHT = 14 -- the shadow he comes out of opens this far above him

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart
    local startCFrame = rootPart.CFrame

    SkillVFXUtils:PlaySound(params, sounds, rootPart)
    -- The teleport only returns home at the very end
    SkillVFXUtils:ReturnHomeOnCut(params, unit)

    local function emitAtRoot(effect: PVInstance, extraHeight: number?)
        SkillVFXUtils:Emit(params, effect, rootPart:GetPivot() + Vector3.new(0, OFFSET_Y + (extraHeight or 0), 0))
    end

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false))

    -- Sinks into a shadow at home and drops out of one above the target
    emitAtRoot(meshes.ShadowTp)

    task.wait(0.1)
    rootPart.CFrame = SkillVFXUtils:GetLandingCFrame(params, unit, startCFrame)

    task.wait(0.02)
    emitAtRoot(meshes.ShadowTp, SHADOW_EXIT_HEIGHT)

    task.wait(0.18)
    emitAtRoot(meshes.SkyHover)

    task.wait(0.5)
    emitAtRoot(meshes.Down)

    task.wait(0.12)
    emitAtRoot(meshes.FloorImpact)

    task.wait(0.7)
    rootPart.CFrame = startCFrame
end

return Skill
