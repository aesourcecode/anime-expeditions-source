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

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    -- Start
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Atk1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(sound, animationTrack)

    task.wait(0.5)

    local mainThread = task.spawn(function()
        for i = 1, 3 do
            task.wait(0.15)

            local thread = task.spawn(function()
                local balls = Meshes.atk1:FindFirstChild("ball"):Clone()
                balls.Parent = EffectsFolder
                balls.CFrame = UnitRootPartCFrame * CFrame.new(math.random(-5, 5), math.random(1, 3), math.random(1, 5))
                VFXMaid:AddVFX(balls)

                timeManager:Emit(balls.emit)
                timeManager:Toggle(balls.Orb, true)

                local thread = task.spawn(function()
                    local startTime = timeManager.Time
                    local duration = 0.68 -- duração da flutuação em segundos
                    local amplitude = 0.04 -- altura máxima de flutuação

                    while timeManager.Time - startTime < duration do
                        local elapsed = timeManager.Time - startTime
                        local offset = math.sin(elapsed * math.pi * 1) * amplitude
                        balls.CFrame = balls.CFrame * CFrame.new(0, offset, 0)
                        task.wait(0.01)
                    end
                end)
                VFXMaid:AddVFX(thread)

                task.wait(0.68)

                local rocketpos = balls.Position
                local enemypos = TargetRootPartCFrame.Position
                    + Vector3.new(math.random(-1, 1), math.random(0, 1), math.random(-1, 1))
                local magnitude = (rocketpos - enemypos).magnitude
                local duration = 0.22
                local LookAt = CFrame.new(rocketpos, enemypos)
                local Time = math.random(-15, 15) / 100
                local Time2 = math.random(-15, 15) / 200

                local thread = task.spawn(function()
                    local elapsed = 0

                    while elapsed < duration do
                        local step = elapsed / duration

                        balls.CFrame = LookAt
                            * CFrame.new(
                                math.sin(math.rad(step * -180)) * (15 * Time),
                                math.sin(math.rad(step * 180)) * (5 * Time2),
                                -magnitude * step
                            )
                        elapsed += RunService.Heartbeat:Wait() * timeManager.Speed
                    end

                    local ex = Meshes.atk1:FindFirstChild("Part"):Clone()
                    ex.Parent = EffectsFolder
                    ex.CFrame = balls.CFrame * CFrame.new(0, 0, 0)
                    VFXMaid:AddVFX(ex)
                    timeManager:Emit(ex)
                    balls:Destroy()
                end)
                VFXMaid:AddVFX(thread)
            end)

            VFXMaid:AddVFX(thread)
        end
    end)

    VFXMaid:AddVFX(mainThread)
    task.wait(1)
end

return Skill
