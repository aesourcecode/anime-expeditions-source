local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local DASH_LIFT = 0.5 -- studs above his placed height at the end of the dash

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local targetCFrame = params.TargetCFrame
    local targetPosition = targetCFrame.Position
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart
    local startCFrame = rootPart.CFrame

    SkillVFXUtils:PlaySound(params, sounds, rootPart)
    -- The dash only returns home at the very end
    SkillVFXUtils:ReturnHomeOnCut(params, unit)

    -- Moves `subject` along a bezier through `points`, easing out (cubic)
    local function moveAlongBezier(subject: PVInstance, duration: number, ...: Vector3)
        local points = { ... }
        local root = if subject:IsA("Model") then subject.PrimaryPart else subject
        local rotation, wasAnchored = root.CFrame.Rotation, root.Anchored
        root.Anchored = true
        vfxMaid:GiveTasks(function()
            root.Anchored = wasAnchored
        end)

        local elapsed = 0
        while elapsed < duration do
            local alpha = 1 - (1 - elapsed / duration) ^ 3

            local p = table.clone(points)
            for k = #p - 1, 1, -1 do
                for i = 1, k do
                    p[i] = p[i]:Lerp(p[i + 1], alpha)
                end
            end

            subject:PivotTo(CFrame.new(p[1]) * rotation)
            elapsed += RunService.Heartbeat:Wait() * timeManager.Speed
        end

        subject:PivotTo(CFrame.new(points[#points]) * rotation)
        root.Anchored = wasAnchored
    end

    local from = startCFrame.Position
    -- TargetCFrame is the enemy's point on the path, not its root, so end the dash at his
    -- own height
    local flatTarget = Vector3.new(targetPosition.X, from.Y, targetPosition.Z)
    local to = flatTarget - (flatTarget - from).Unit * 4 + Vector3.yAxis * DASH_LIFT
    local mid = (from + to) * 0.5 + Vector3.yAxis * 2

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false))

    task.wait(0.6)
    SkillVFXUtils:Emit(params, meshes.SetOff, rootPart:GetPivot())

    task.wait(0.3)
    SkillVFXUtils:Emit(params, meshes.Dash, rootPart:GetPivot())

    task.wait(0.35)
    vfxMaid:Add(task.spawn(function()
        moveAlongBezier(rootPart, 0.6, from, mid, to)
    end))

    task.wait(0.45)
    SkillVFXUtils:Emit(params, meshes.SlashOne, targetCFrame)

    task.wait(0.95)
    SkillVFXUtils:Emit(params, meshes.SlashTwo, targetCFrame + rootPart.CFrame.LookVector * -7)

    task.wait(0.5)
    unit:PivotTo(startCFrame)
end

return Skill
