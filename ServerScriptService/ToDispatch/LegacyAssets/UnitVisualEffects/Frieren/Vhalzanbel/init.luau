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

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    -- Start
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill2, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(sound, animationTrack)
    timeManager:AdjustAnimationTrack(animationTrack, 1.2)

    task.wait(0.6)
    local Part = Meshes.atk3.Part:Clone()
    Part.CFrame = TargetRootPartCFrame
    Part.Parent = EffectsFolder
    VFXMaid:AddVFX(Part)
    timeManager:Emit(Part)

    task.wait(0.15)
    local atk = Meshes.atk3.atk:Clone()
    atk.part.CFrame = TargetRootPartCFrame
    atk.Parent = EffectsFolder
    VFXMaid:AddVFX(atk)
    timeManager:Emit(atk)

    task.wait(0.05)
    TweenService:Create(atk.part.PointLight, TweenInfo.new(0.35), { Range = 18 }):Play()
    timeManager:AdjustAnimationTrack(animationTrack, 1.85)

    local thread = task.spawn(function()
        for i = 1, 6 do
            task.wait(0.05)
            local nested = task.spawn(function()
                local rock1 = Meshes.atk3.rock:Clone()
                rock1.CFrame = TargetRootPartCFrame
                    * CFrame.new(math.random(-14, 14), math.random(-5, -5), math.random(-14, 14))
                rock1.Parent = EffectsFolder
                rock1.Size = Vector3.new(math.random(1, 2.5), math.random(1, 2.5), math.random(1, 2.5))
                VFXMaid:AddVFX(rock1)

                local Transparencyshoottween = TweenService:Create(
                    rock1,
                    TweenInfo.new(1.24, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0),
                    {
                        Rotation = Vector3.new(math.random(-100, 100), math.random(-100, 100), math.random(-100, 100))
                    }
                ):Play()
                local Transparencyshoottween = TweenService:Create(
                    rock1,
                    TweenInfo.new(1.24, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0),
                    {
                        CFrame = rock1.CFrame * CFrame.new(math.random(-3, 3), math.random(25, 42), math.random(-3, 3))
                    }
                ):Play()
                task.wait(1.25)
                rock1.Anchored = false
            end)
            VFXMaid:AddVFX(nested)
        end
    end)
    VFXMaid:AddVFX(thread)

    local thread = task.spawn(function()
        for i = 1, 3 do
            local trail1 = Meshes.atk3.Trail1:Clone()
            trail1.Parent = EffectsFolder
            trail1.Position = TargetRootPartCFrame.Position + Vector3.new(0, -2, 0)
            VFXMaid:AddVFX(trail1)
            TweenService:Create(trail1, TweenInfo.new(0.35), { Position = trail1.Position + Vector3.new(0, 18, 0) })
                :Play()
            TweenService:Create(trail1, TweenInfo.new(0.35), { Orientation = Vector3.new(0, 500, 0) }):Play()

            task.wait(0.35)
            timeManager:ToggleParticles(trail1, false)
        end
    end)
    VFXMaid:AddVFX(thread)

    task.wait(1)
    timeManager:AdjustAnimationTrack(animationTrack, 1)
    TweenService:Create(atk.part.PointLight, TweenInfo.new(0.5), { Range = 0 }):Play()

    local aaaaaa = Meshes.atk3.aaaaaa:Clone()
    aaaaaa.CFrame = TargetRootPartCFrame * CFrame.new(0, 1, 0)
    aaaaaa.Parent = EffectsFolder
    VFXMaid:AddVFX(aaaaaa)
    timeManager:Emit(aaaaaa)
end

return Skill
