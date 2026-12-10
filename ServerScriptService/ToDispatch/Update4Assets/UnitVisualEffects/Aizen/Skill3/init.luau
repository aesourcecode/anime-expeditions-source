local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

-- // Tuning, in seconds at 1x game speed
local CAST_TIME = 0.6
local GROW_TIME = 1
local WALL_STAGGER = 0
local EXPLODE_DELAY = 0.3
local WALL_FADE = 0.15
local CLEANUP_TIME = 3
local MIN_HEIGHT = 0.05

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local particles = timeManager:GetParticles()
    local targetPosition = params.TargetCFrame.Position
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart
    local savedDirection = rootPart.CFrame.LookVector

    SkillVFXUtils:PlaySound(params, sounds, rootPart)

    -- Grows the wall up from its bottom edge
    local function growPart(part: BasePart, delay: number)
        local finalSize = part.Size
        local bottom = part.CFrame * CFrame.new(0, -finalSize.Y * 0.5, 0)

        part.Size = Vector3.new(finalSize.X, MIN_HEIGHT, finalSize.Z)
        part.CFrame = bottom * CFrame.new(0, MIN_HEIGHT * 0.5, 0)
        particles:AbsoluteEmit(part)

        timeManager.TweenService
            :Create(
                part,
                timeManager.TweenInfo.new(GROW_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, delay),
                {
                    Size = finalSize,
                    CFrame = bottom * CFrame.new(0, finalSize.Y * 0.5, 0)
                }
            )
            :Play()
    end

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action3, false))

    task.wait(CAST_TIME)

    local box = SkillVFXUtils:Spawn(
        params,
        meshes["Kurohitsugi "],
        CFrame.lookAt(targetPosition, targetPosition + savedDirection)
    )

    local wallGroups = {}
    for _, child in box:GetChildren() do
        if not child.Name:match("^Wall%d+$") then
            continue
        end

        local group = { name = child.Name, parts = {} }
        for _, descendant in child:GetDescendants() do
            if descendant:IsA("BasePart") then
                table.insert(group.parts, descendant)
            end
        end
        if #group.parts > 0 then
            table.insert(wallGroups, group)
        end
    end
    table.sort(wallGroups, function(a, b)
        return a.name < b.name
    end)

    for i, group in wallGroups do
        local delay = (i - 1) * WALL_STAGGER
        for _, part in group.parts do
            growPart(part, delay)
        end
    end

    local fx = box:FindFirstChild("FX")
    if fx then
        particles:AbsoluteEmit(fx)
    end

    task.wait(GROW_TIME + math.max(#wallGroups - 1, 0) * WALL_STAGGER + EXPLODE_DELAY)

    local explosion = box:FindFirstChild("Explosion") or box:FindFirstChild("Expolosion")
    particles:AbsoluteEmit(explosion)
    if WALL_FADE > 0 then
        for _, group in wallGroups do
            for _, part in group.parts do
                SkillVFXUtils:Tween(params, part, WALL_FADE, { Transparency = 1 })
            end
        end
    end

    task.wait(CLEANUP_TIME)
    box:Destroy()
end

return Skill
