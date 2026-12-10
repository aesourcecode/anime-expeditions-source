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
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill4, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(sound, animationTrack)

    task.wait(1.2)
    local aura = Meshes.atk5.aura:Clone()
    aura.root.CFrame = UnitRootPartCFrame * CFrame.new(0, 0, 0)
    aura.Parent = EffectsFolder
    timeManager:Emit(aura)
    VFXMaid:AddVFX(aura)
    timeManager:AdjustAnimationTrack(animationTrack, 2)

    task.wait(0.25)
    local thread = task.spawn(function()
        for i = 1, 5 do
            task.wait(0.05)
            task.spawn(function()
                local rock1 = Meshes.atk5.rock:Clone()
                rock1.CFrame = TargetRootPartCFrame
                    * CFrame.new(math.random(-22, 22), math.random(-5, -5), math.random(-22, 22))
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
                task.wait(1.45)
                rock1.Anchored = false
            end)
        end
    end)
    VFXMaid:AddVFX(thread)

    local thread = task.spawn(function()
        for i = 1, 4 do
            local trail1 = Meshes.atk5.Trail1:Clone()
            trail1.Parent = EffectsFolder
            trail1.Position = UnitRootPartCFrame.Position + Vector3.new(0, -2, 0)
            TweenService:Create(trail1, TweenInfo.new(0.35), { Position = trail1.Position + Vector3.new(0, 22, 0) })
                :Play()
            TweenService:Create(trail1, TweenInfo.new(0.35), { Orientation = Vector3.new(0, 500, 0) }):Play()
            VFXMaid:AddVFX(trail1)

            task.wait(0.3)
            timeManager:ToggleParticles(trail1, false)
        end
    end)
    VFXMaid:AddVFX(thread)

    task.wait(2)
    timeManager:AdjustAnimationTrack(animationTrack, 1)
end

return Skill
