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
    VFXMaid:GiveTasks(sound)

    local animationTrack = timeManager:PlayAnimation(
        unit,
        Animations:FindFirstChildOfClass("Animation"),
        Enum.AnimationPriority.Action3,
        false
    )
    VFXMaid:GiveTasks(animationTrack)

    local Model = Meshes.atk3:FindFirstChild("Model"):Clone()
    Model.rootpart.CFrame = UnitRootPartCFrame * CFrame.new(0, -1.5, -2.4)
    Model.Parent = EffectsFolder
    VFXMaid:AddVFX(Model, 5)

    local thread = task.spawn(function()
        for i = 1, 1 do
            local trail1 = Meshes.atk3.Trail1:Clone()
            trail1.Parent = EffectsFolder
            trail1.Position = UnitRootPartCFrame.Position + Vector3.new(0, -2, 0)
            VFXMaid:AddVFX(trail1, 4)
            TweenService:Create(trail1, TweenInfo.new(0.4), { Position = trail1.Position + Vector3.new(0, 5, 0) })
                :Play()
            TweenService:Create(trail1, TweenInfo.new(0.4), { Orientation = Vector3.new(0, 500, 0) }):Play()

            task.wait(0.4)
            timeManager:ToggleParticles(trail1, false)
        end
    end)
    VFXMaid:AddVFX(thread)

    TweenService:Create(
        Model.rootpart.PointLight,
        TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
        { Range = 12 }
    ):Play()

    local thread = task.spawn(function()
        local maxSize = 0.65 -- Defina o tamanho máximo desejado
        local step = 0.01
        local duration = 0.15 -- Defina a duração total do crescimento em segundos

        local numSteps = maxSize / step
        local interval = duration / numSteps

        for i = 1, numSteps do
            local t = i / numSteps
            local smoothScale = t ^ 0.15 * maxSize -- Função de interpolação cúbica
            Model:ScaleTo(smoothScale)
            task.wait(interval)
        end
    end)
    VFXMaid:AddVFX(thread)

    task.wait(1.1)
    TweenService:Create(
        Model.rootpart.PointLight,
        TweenInfo.new(0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
        { Range = 26 }
    ):Play()

    for _, v in ipairs(Model.beam:GetDescendants()) do
        if v:IsA("Beam") then
            TweenService:Create(v, TweenInfo.new(0.1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
                Width0 = 0,
                Width1 = 0
            }):Play()
        end
    end
    timeManager:ToggleParticles(Model, false)

    local atk = Meshes.atk3:FindFirstChild("atk"):Clone()
    atk.Parent = EffectsFolder
    atk.part.CFrame = UnitRootPartCFrame * CFrame.new(0, 0, 0)
    VFXMaid:AddVFX(atk, 5)
    timeManager:Emit(atk)

    local thread = task.spawn(function()
        local baseX = 6 -- tamanho inicial
        local baseY = 6
        local baseZ = 6
        local finalX = 17 -- tamanho máximo
        local finalY = 17
        local finalZ = 17

        local totalSpikes = 12

        for count = 1, totalSpikes do
            for i = 1, 1 do
                local nestedThread = task.spawn(function()
                    -- Proporção de crescimento (0 → 1)
                    local t = count / totalSpikes

                    -- Interpolação linear
                    local x = baseX + (finalX - baseX) * t
                    local y = baseY + (finalY - baseY) * t
                    local z = baseZ + (finalZ - baseZ) * t

                    local IceShade = Meshes.atk3.ice:Clone()
                    IceShade.Parent = workspace.CurrentCamera
                    IceShade.Size = Vector3.new(x, z, y)

                    IceShade.CFrame = UnitRootPartCFrame
                        * CFrame.new(0, -1, -1.5)
                        * CFrame.new(math.random(-3, 3), -y, -(count * 1.5))
                        * CFrame.fromEulerAnglesYXZ(math.rad(math.random(-5, 5)), math.rad(math.random(-125, 55)), 0)

                    VFXMaid:AddVFX(IceShade, 4)
                    timeManager:ToggleParticles(IceShade, true)

                    TweenService:Create(
                        IceShade,
                        TweenInfo.new(0.1, Enum.EasingStyle.Back, Enum.EasingDirection.InOut),
                        {
                            Position = IceShade.Position + Vector3.new(0, y, 0)
                        }
                    ):Play()

                    task.wait(1.05)

                    TweenService:Create(
                        IceShade.PointLight,
                        TweenInfo.new(0.2, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut),
                        {
                            Range = 6
                        }
                    ):Play()

                    task.wait(0.15)
                    timeManager:Emit(IceShade.Explosion)

                    timeManager:ToggleParticles(IceShade, false)

                    TweenService:Create(
                        IceShade,
                        TweenInfo.new(0.1, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut),
                        {
                            Transparency = 1
                        }
                    ):Play()

                    task.wait()

                    TweenService:Create(
                        IceShade.PointLight,
                        TweenInfo.new(0.2, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut),
                        {
                            Range = 0
                        }
                    ):Play()
                end)
                VFXMaid:AddVFX(nestedThread)
            end
            task.wait(0.01) -- pequeno delay entre os spawns pra ver o crescimento
        end

        TweenService:Create(
            Model.rootpart.PointLight,
            TweenInfo.new(0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
            { Range = 0 }
        ):Play()
    end)
    VFXMaid:AddVFX(thread)

    task.wait(1)
end

return Skill
