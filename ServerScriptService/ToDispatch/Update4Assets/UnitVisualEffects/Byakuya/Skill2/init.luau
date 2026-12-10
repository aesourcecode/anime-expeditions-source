local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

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
    -- He only teleports home at the very end
    SkillVFXUtils:ReturnHomeOnCut(params, unit)

    local function teleport(cframe: CFrame)
        SkillVFXUtils:Emit(params, meshes.TP, rootPart:GetPivot())
        task.wait(0.03)
        rootPart.CFrame = cframe
        task.wait(0.02)
        SkillVFXUtils:Emit(params, meshes.TP, rootPart:GetPivot())
    end

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false))

    -- -- TargetCFrame is the enemy's point on the path, not its root, so keep his own
    -- height local landing = Vector3.new(targetPosition.X, startCFrame.Y,
    -- targetPosition.Z) teleport(CFrame.lookAt(landing, landing + savedDirection) -
    -- savedDirection * 2)

    task.wait(0.2)
    SkillVFXUtils:Emit(params, meshes.Spin, rootPart:GetPivot())

    task.wait(1.6)
    teleport(startCFrame)
end

return Skill
