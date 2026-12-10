local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules
local Types = require(Shared:WaitForChild("Types"))

-- Skill
local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local TweenInfo = timeManager.TweenInfo
    local TweenService = timeManager.TweenService
    local VFXMaid = params.VFXMaid

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame

    -- // Start
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:GiveTasks(sound)

    local animationTrack = timeManager:PlayAnimation(
        unit,
        Animations:FindFirstChildOfClass("Animation"),
        Enum.AnimationPriority.Action3,
        false
    )
    VFXMaid:GiveTasks(animationTrack)

    local emit = Meshes.atk1.emit:Clone()
    emit.root.CFrame = UnitRootPartCFrame
    emit.Parent = EffectsFolder
    VFXMaid:AddVFX(emit, 4.75)
    timeManager:Emit(emit)

    task.wait(0.3)

    local ball = Meshes.atk1.Mesh1:Clone()
    ball.CFrame = UnitRootPartCFrame * CFrame.new(0, 1.5, 0)
    ball.Parent = EffectsFolder
    ball.Size = Vector3.new(3, 3, 3)
    ball.Transparency = 0.5
    VFXMaid:AddVFX(ball, 3)

    task.wait(0.001)
    local shrink = TweenService:Create(ball, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
        Size = Vector3.new(0, 0, 0),
        Transparency = 1
    })
    shrink:Play()

    local trail1 = Meshes.atk1.Trail1:Clone()
    trail1.Parent = EffectsFolder
    trail1.Position = UnitRootPartCFrame.Position + Vector3.new(0, -2, 0)
    VFXMaid:AddVFX(trail1, 4)
    TweenService:Create(trail1, TweenInfo.new(0.5), { Position = trail1.Position + Vector3.new(0, 6, 0) }):Play()
    TweenService:Create(trail1, TweenInfo.new(0.5), { Orientation = Vector3.new(0, 500, 0) }):Play()

    task.wait(0.6)
    local spawnvfx = Meshes.atk1.spawnvfx:Clone()
    spawnvfx.CFrame = TargetRootPartCFrame * CFrame.new(0, -1.2, 0)
    spawnvfx.Parent = EffectsFolder
    VFXMaid:AddVFX(spawnvfx, 3.75)
    timeManager:Emit(spawnvfx)

    local ball1 = Meshes.atk1.Mesh1:Clone()
    ball1.CFrame = TargetRootPartCFrame * CFrame.new(0, 1.5, 0)
    ball1.Parent = EffectsFolder
    ball1.Size = Vector3.new(32, 32, 32)
    ball1.Transparency = 0.5
    VFXMaid:AddVFX(ball1, 3)

    task.wait(0.001)
    local shrink = TweenService:Create(ball1, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
        Size = Vector3.new(0, 0, 0),
        Transparency = 1
    })
    shrink:Play()

    local thread = task.spawn(function()
        for i = 1, 5 do
            task.wait(0.05)

            local b = Meshes.atk1.Model:Clone()
            b.part.CFrame = TargetRootPartCFrame
                * CFrame.new(math.random(-7, 7), math.random(-0, 5), math.random(-7, 7))
            b.part.Orientation = Vector3.new(math.random(-5, 5), math.random(-360, 360), math.random(-5, 5))
            b.Parent = EffectsFolder
            VFXMaid:AddVFX(b, 2.75)
            timeManager:Emit(b.part)

            local Mesh = Meshes.atk1.Mesh:Clone()
            Mesh.CFrame = b.part.CFrame
            Mesh.Size = Vector3.new(8, 8, 8)
            Mesh.Parent = EffectsFolder
            VFXMaid:AddVFX(b, 2.75)

            task.wait(0.01)
            TweenService:Create(
                Mesh,
                TweenInfo.new(0.15, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0),
                { Size = Vector3.new() }
            ):Play()

            local thread = task.spawn(function()
                TweenService:Create(
                    b.part,
                    TweenInfo.new(0.2, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0),
                    { CFrame = b.part.CFrame * CFrame.new(0, 0.75, 0) }
                ):Play()
                task.wait(0.21)

                local startCF = b.part.CFrame
                local shaking = true

                local nested = task.spawn(function()
                    task.wait(0.5)
                    shaking = false
                end)
                VFXMaid:AddVFX(nested)

                local nested = task.spawn(function()
                    while shaking do
                        TweenService:Create(b.part, TweenInfo.new(0.05), {
                            CFrame = startCF
                                * CFrame.new(math.random(-6, 6) / 10, math.random(-6, 6) / 10, math.random(-6, 6) / 10)
                        }):Play()
                        task.wait(0.05)
                    end
                end)
                VFXMaid:AddVFX(nested)
            end)
            VFXMaid:AddVFX(thread)

            local thread = task.spawn(function()
                task.wait(0.5)

                local Mesh = Meshes.atk1.Mesh:Clone()
                Mesh.CFrame = b.part.CFrame
                Mesh.Size = Vector3.new()
                Mesh.Parent = EffectsFolder
                VFXMaid:AddVFX(b, 1.75)
                TweenService:Create(
                    Mesh,
                    TweenInfo.new(0.15, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0),
                    { Size = Vector3.new(33, 33, 33), Transparency = 1 }
                ):Play()

                timeManager:ToggleParticles(b, false)
                timeManager:Emit(b.ta.emit)
                b.imp.Transparency = 1
                b.ta.Transparency = 1
            end)
            VFXMaid:AddVFX(thread)
        end
    end)
    VFXMaid:AddVFX(thread)
    task.wait(0.3)
end

return Skill
