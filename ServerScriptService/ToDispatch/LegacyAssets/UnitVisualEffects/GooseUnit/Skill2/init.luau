local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Types = require(Shared:WaitForChild("Types"))

-- Skill
local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local TweenInfo = timeManager.TweenInfo
    local TweenService = timeManager.TweenService

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local UnitRootPartPosition = UnitRootPartCFrame.Position

    local TargetRootPartCFrame = params.TargetCFrame
    local TargetRootPartPosition = TargetRootPartCFrame.Position

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    -- Start
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:GiveTasks(sound)

    local animationTrack = timeManager:PlayAnimation(
        unit,
        Animations:FindFirstChildOfClass("Animation"),
        Enum.AnimationPriority.Action3,
        false
    )
    VFXMaid:GiveTasks(animationTrack)

    task.wait(0.65)
    local trail1 = Meshes.atk2.Trail1:Clone()
    trail1.Parent = EffectsFolder
    trail1.Position = UnitRootPartPosition + Vector3.new(0, -2, 0)
    VFXMaid:AddVFX(trail1, 4)
    TweenService:Create(trail1, TweenInfo.new(0.5), { Position = trail1.Position + Vector3.new(0, 6, 0) }):Play()
    TweenService:Create(trail1, TweenInfo.new(0.5), { Orientation = Vector3.new(0, 500, 0) }):Play()

    local root = Meshes.atk2.root:Clone()
    root.CFrame = UnitRootPartCFrame
    root.Parent = EffectsFolder
    VFXMaid:AddVFX(root, 6)
    timeManager:Emit(root)

    task.wait(0.3)
    local Ground = Meshes.atk2.Ground:Clone()
    Ground.CFrame = TargetRootPartCFrame * CFrame.new(0, -1, 0)
    Ground.Parent = EffectsFolder
    VFXMaid:AddVFX(Ground, 6)
    timeManager:Emit(Ground)
    TweenService:Create(
        Ground.PointLight,
        TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0),
        { Range = 16 }
    ):Play()

    local thread = task.spawn(function()
        for i = 1, 30 do
            local ball = Meshes.atk2.ball1:Clone()
            ball.CFrame = UnitRootPartCFrame * CFrame.new(math.random(-4, 4), math.random(-2, 3), math.random(-3, 3))
            ball.Parent = EffectsFolder
            VFXMaid:AddVFX(ball, 3)

            local rocketpos = ball.Position
            local enemypos = TargetRootPartPosition
                + Vector3.new(math.random(-8, 8), math.random(-1, 8), math.random(-8, 8))

            local magnitude = (rocketpos - enemypos).magnitude
            local LookAt = CFrame.new(rocketpos, enemypos)
            TweenService:Create(
                ball,
                TweenInfo.new(0.15, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0),
                { CFrame = ball.CFrame * CFrame.new(0, 0.5, 0) }
            ):Play()

            local duration = 0.2
            local Time = math.random(-35, 35) / 100
            local Time2 = math.random(-35, 35) / 200

            local thread = task.spawn(function()
                task.wait(0.2)
                local startTime = timeManager.Time
                local elapsed = 0

                while elapsed < duration do
                    local step = elapsed / duration
                    ball.CFrame = LookAt
                        * CFrame.new(
                            math.sin(math.rad(step * -180)) * (15 * Time),
                            math.sin(math.rad(step * 180)) * (5 * Time2),
                            -magnitude * step
                        )
                    elapsed += RunService.Heartbeat:Wait() * timeManager.Speed
                end

                timeManager:Emit(ball.A2b)
                timeManager:ToggleParticles(ball, false)
            end)
            VFXMaid:AddVFX(thread)
            task.wait(0.05)
        end
    end)
    task.wait(1)
end

return Skill
