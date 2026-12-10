local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local STAND_OFF = 2 -- studs short of the target, along her facing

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
        SkillVFXUtils:Emit(params, effect, rootPart:GetPivot())
    end

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false))

    task.wait(0.2)
    -- TargetCFrame is the enemy's point on the path, not its root, so keep her own height
    local landing = Vector3.new(targetPosition.X, startCFrame.Y, targetPosition.Z)
    rootPart.CFrame = CFrame.lookAt(landing, landing + savedDirection) - savedDirection * STAND_OFF

    task.wait(0.35)
    emitAtRoot(meshes.SlashOne)

    task.wait(0.9)
    emitAtRoot(meshes.SlashTwo)

    task.wait(0.65)
    emitAtRoot(meshes.SlasThree)

    task.wait(0.8)
    emitAtRoot(meshes.SlashLast)

    task.wait(0.8)
    rootPart.CFrame = startCFrame
end

return Skill
