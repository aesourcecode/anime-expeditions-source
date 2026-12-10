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
    local TargetRootPartCFrame = params.TargetCFrame
    local Target = params.Target

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    local UnitStats = params.UnitStats or {}
    local Range = UnitStats.Range or 20

    -- Start
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(sound, animationTrack)
    timeManager:AdjustAnimationTrack(animationTrack, 1)

    local Part2 = Meshes.atk1:FindFirstChild("Part2"):Clone()
    Part2.Parent = EffectsFolder
    Part2.CFrame = UnitRootPartCFrame * CFrame.new(0, 0, -0)
    timeManager:Toggle(Part2, true)
    VFXMaid:AddVFX(Part2)

    task.wait(0.5)

    local atk1 = Meshes.atk1:FindFirstChild("atk1"):Clone()
    atk1.Parent = EffectsFolder
    atk1.root.CFrame = UnitRootPartCFrame * CFrame.new(0, 0, -3)
    VFXMaid:AddVFX(atk1)

    local atk = Meshes.atk1:FindFirstChild("atk"):Clone()
    atk.Parent = EffectsFolder
    atk.part.CFrame = UnitRootPartCFrame * CFrame.new(0, 0, -3)
    VFXMaid:AddVFX(atk)

    local Model = Meshes.atk1:FindFirstChild("Model"):Clone()
    Model.Parent = EffectsFolder
    Model.part.CFrame = UnitRootPartCFrame * CFrame.new(0, 0, -2.5)
    timeManager:Emit(Model)
    VFXMaid:AddVFX(Model)

    task.wait(0.75)
    timeManager:AdjustAnimationTrack(animationTrack, 1.5)

    local thread = task.spawn(function()
        for i = 1, 12 do
            local destroco = Meshes.atk1:FindFirstChild("Part1"):Clone()
            destroco.CFrame = UnitRootPartCFrame * CFrame.new(math.random(-3, 3), math.random(-3, 3), math.random(0, 1))
            destroco.Parent = EffectsFolder
            VFXMaid:AddVFX(destroco)

            local kp = UnitRootPartCFrame.Position
            local enemypos = (UnitRootPartCFrame * CFrame.new(0, 0, -Range)).Position
                + Vector3.new(math.random(-6, 6), math.random(-2, 6), math.random(-5, -1))
            local magnitude = (kp - enemypos).magnitude
            local LookAt = CFrame.new(kp, enemypos)

            local Time = math.random(-35, 35) / 100
            local Time2 = math.random(-35, 35) / 100

            local duration = 0.22
            local elapsed = 0

            local nested = task.spawn(function()
                while elapsed < duration do
                    local step = elapsed / duration
                    destroco.CFrame = LookAt
                        * CFrame.new(
                            math.sin(math.rad(step * -180)) * (45 * Time),
                            math.sin(math.rad(step * 180)) * (15 * Time2),
                            -magnitude * step
                        )
                    elapsed += RunService.Heartbeat:Wait() * timeManager.Speed
                end
                timeManager:ToggleParticles(destroco, false)
            end)

            VFXMaid:AddVFX(nested)
            task.wait(0.1)
        end
    end)

    VFXMaid:AddVFX(thread)
    timeManager:Emit(atk)
    timeManager:Emit(atk1)

    atk1.Core2.CFrame = UnitRootPartCFrame
    TweenService:Create(atk1.Core2, TweenInfo.new(0.1), { CFrame = UnitRootPartCFrame * CFrame.new(0, 0, -Range) })
        :Play()

    task.wait(1)

    timeManager:Emit(atk)
    timeManager:ToggleParticles(Part2, false)
    TweenService:Create(atk1.Core2.PointLight, TweenInfo.new(0.05), { Range = 0 }):Play()

    task.wait(0.01)
    for i, v in pairs(atk1.Core2:GetChildren()) do
        if v:IsA("Attachment") then
            TweenService:Create(v, TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), {
                Position = Vector3.new()
            }):Play()
        end
    end

    TweenService:Create(atk1.Core2, TweenInfo.new(0.3), { CFrame = atk1.Core2.CFrame * CFrame.new(0, 0, -3) }):Play()
    for i, v in pairs(atk1.Core2:GetChildren()) do
        if v:IsA("Beam") then
            local Transparencyshoottween = TweenService:Create(
                v,
                TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0),
                { Width0 = 0, Width1 = 0, CurveSize0 = 0, CurveSize1 = 0 }
            ):Play()
        end
    end
end

return Skill
