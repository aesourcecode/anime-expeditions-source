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
function Bezier(t, p0, p1, p2)
    return (1 - t) ^ 2 * p0 + 2 * (1 - t) * t * p1 + t ^ 2 * p2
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
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(sound, animationTrack)

    local emits = Meshes.atk1.emits:Clone()
    emits.Parent = effectsfolder
    emits.rootpart.CFrame = UnitRootPartCFrame
    VFXMaid:AddVFX(emits)
    timeManager:Emit(emits)
    task.wait(0.85)

    local thread = task.spawn(function()
        for i = 1, 5 do
            task.wait(0.05)
            local trail1 = Meshes.atk1.trail:Clone()
            trail1.Parent = effectsfolder
            trail1.Position = rt.Position + Vector3.new(0, 2, 1)
            VFXMaid:AddVFX(trail1)
            TweenService:Create(trail1, TweenInfo.new(0.5), {
                Orientation = Vector3.new(math.random(-360, 360), math.random(-360, 360), math.random(-360, 360))
            }):Play()
        end
    end)
    VFXMaid:AddVFX(thread)

    task.wait(0.1)
    for i = 1, 15 do
        task.wait(0.05)

        local thread = task.spawn(function()
            local part1 = Instance.new("Part")
            part1.CFrame = UnitRootPartCFrame * CFrame.new(0, 2, 1)
            part1.Size = Vector3.new()
            part1.Transparency = 0
            part1.Anchored = true
            part1.CanCollide = false
            part1.CanTouch = false
            VFXMaid:AddVFX(part1)

            local blood = Meshes.atk1:FindFirstChild("Model"):Clone()
            blood.Part.CFrame = part1.CFrame * CFrame.new(math.random(-5, 5), math.random(-2.5, 4), math.random(1, 5))
            blood.Parent = effectsfolder
            VFXMaid:AddVFX(blood)

            local Part = Meshes.atk1:FindFirstChild("Part"):Clone()
            Part.CFrame = blood.Part.CFrame
            Part.Parent = effectsfolder
            VFXMaid:AddVFX(Part)
            timeManager:Emit(Part)

            task.wait(0.1)
            timeManager:ToggleParticles(blood, true)
            blood.blood.BG.Enabled = true
            blood.blood.BG2.Enabled = true
            blood.blood.Fill.Enabled = true
            blood.blood.Fill2.Enabled = true
            blood.blood.LIBE.Enabled = true
            blood.blood.LIBE2.Enabled = true

            task.wait(0.5)
            local part = blood.Part -- sua blood part
            local forwardDirection = part.CFrame.LookVector -- direção pra frente
            local distance = math.random(15, 18) -- distância random

            local goal = {
                CFrame = part.CFrame + forwardDirection * distance
            }

            local tweenInfo = TweenInfo.new(
                0.05, -- duração
                Enum.EasingStyle.Linear,
                Enum.EasingDirection.Out
            )

            local tween = TweenService:Create(part, tweenInfo, goal)
            tween:Play()

            local thread = task.spawn(function()
                task.wait(0.1)

                local Part1 = Meshes.atk1:FindFirstChild("Part1"):Clone()
                Part1.CFrame = blood.Part.CFrame
                Part1.Parent = effectsfolder
                VFXMaid:AddVFX(Part1, 5)

                timeManager:Emit(Part1)

                for _, v in pairs(blood.blood:GetChildren()) do
                    if v:IsA("Beam") then
                        TweenService:Create(v, TweenInfo.new(0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
                            Width0 = 0,
                            Width1 = 0
                        }):Play()
                    end
                end
                timeManager:ToggleParticles(blood, false)
            end)
            VFXMaid:AddVFX(thread)
        end)
        VFXMaid:AddVFX(thread)
    end
end

return Skill
