local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local effectsfolder = workspace.CurrentCamera

-- Custom modules/functions
local Types = require(Shared:WaitForChild("Types"))

-- Skill
local Skill = {}

local function rand(min, max)
    return math.random() * (max - min) + min
end

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local TweenInfo = timeManager.TweenInfo
    local TweenService = timeManager.TweenService

    local rt = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    -- Start
    local sound = timeManager:PlaySound(rt, Sounds:FindFirstChildOfClass("Sound"))
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill2, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(sound, animationTrack)

    local blood = Meshes.atk2:FindFirstChild("blood"):Clone()
    blood.Part.CFrame = rt.CFrame
    blood.Parent = effectsfolder
    VFXMaid:AddVFX(blood)
    timeManager:Emit(blood)

    local emits = Meshes.atk2.emits:Clone()
    emits.Parent = effectsfolder
    emits.rootpart.CFrame = rt.CFrame
    VFXMaid:AddVFX(emits)
    timeManager:Emit(emits)

    task.wait(0.5)
    local trail1 = Meshes.atk2.Trail1:Clone()
    trail1.Parent = effectsfolder
    trail1.Position = rt.Position + Vector3.new(0, -2, 0)
    VFXMaid:AddVFX(trail1)
    TweenService:Create(trail1, TweenInfo.new(0.5), { Position = trail1.Position + Vector3.new(0, 6, 0) }):Play()
    TweenService:Create(trail1, TweenInfo.new(0.5), { Orientation = Vector3.new(0, 500, 0) }):Play()

    local thread = task.spawn(function()
        for i = 1, 2 do
            task.wait(0.05)
            local trail1 = Meshes.atk2.trail:Clone()
            trail1.Parent = effectsfolder
            trail1.Position = rt.Position + Vector3.new(0, 2, 1)
            VFXMaid:AddVFX(trail1)

            TweenService:Create(trail1, TweenInfo.new(0.25), {
                Orientation = Vector3.new(math.random(-765, 765), math.random(-765, 765), math.random(-765, 765))
            }):Play()
        end
    end)
    VFXMaid:AddVFX(thread)

    local thread = task.spawn(function()
        for i = 1, 12 do
            local ball = Meshes.atk2.ball:Clone()
            ball.CFrame = rt.CFrame * CFrame.new(math.random(-4, 4), math.random(-1, 5), math.random(-1, 5))
            ball.Parent = effectsfolder
            VFXMaid:AddVFX(ball)
            timeManager:Emit(ball.emit)

            local rocketpos = ball.Position
            local enemypos = TargetRootPartCFrame.Position
                + Vector3.new(math.random(-5, 5), math.random(-1, 5), math.random(-5, 5))

            local Time = math.random(-45, 45) / 100
            local Time2 = math.random(-45, 45) / 200
            TweenService:Create(ball, TweenInfo.new(0.5), { CFrame = ball.CFrame * CFrame.new(0, 0.5, 0) }):Play()

            local thread = task.spawn(function()
                task.wait(0.5)
                local magnitude = (rocketpos - enemypos).magnitude
                local LookAt = CFrame.new(rocketpos, enemypos)
                local rocketpos = ball.Position

                task.wait(0.01)
                local elapsed = 0
                local duration = 0.5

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
                timeManager:Emit(ball.Impact)
                timeManager:ToggleParticles(ball, false)
            end)
            VFXMaid:AddVFX(thread)
            task.wait(0.05)
        end
    end)

    VFXMaid:AddVFX(thread)
    task.wait(0.575)
end

return Skill
