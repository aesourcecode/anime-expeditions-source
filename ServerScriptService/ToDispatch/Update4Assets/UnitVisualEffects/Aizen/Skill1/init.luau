local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local FX_OFFSET = Vector3.new(0, -1, 0) -- from his root

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local targetPosition = params.TargetCFrame.Position
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart
    local savedDirection = rootPart.CFrame.LookVector
    local startCFrame = rootPart.CFrame

    SkillVFXUtils:PlaySound(params, sounds, rootPart)
    -- The teleport only returns home at the very end
    SkillVFXUtils:ReturnHomeOnCut(params, unit)

    local function emitAtRoot(effect: PVInstance)
        SkillVFXUtils:Emit(params, effect, rootPart:GetPivot() + FX_OFFSET)
    end

    local function teleport(cframe: CFrame)
        emitAtRoot(meshes.Tp)
        task.wait(0.03)
        rootPart.CFrame = cframe
        task.wait(0.03)
        emitAtRoot(meshes.Tp)
    end

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false))

    task.wait(0.35)
    emitAtRoot(meshes.Floaura)

    task.wait(0.6)
    -- TargetCFrame is the enemy's point on the path, not its root, so keep his own height
    local landing = Vector3.new(targetPosition.X, startCFrame.Y, targetPosition.Z)
    teleport(CFrame.lookAt(landing, landing + savedDirection) - savedDirection * 3)

    task.wait(0.3)
    emitAtRoot(meshes.Slash)

    task.wait(1)
    teleport(startCFrame)
end

return Skill
