local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Utils = require(Shared:WaitForChild("Utils"))
local Types = require(Shared:WaitForChild("Types"))

-- Skill
local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task

    local UnitRootPart = unit.PrimaryPart
    local TweenInfo = timeManager.TweenInfo
    local TweenService = timeManager.TweenService
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame
    local TargetPosition = TargetRootPartCFrame.Position
    local VFXMaid = params.VFXMaid

    local function VFXCreationForBasicStuff(TheFX, CFrameset)
        local Part = TheFX:Clone()
        Part:PivotTo(CFrameset)
        Part.Parent = EffectsFolder
        VFXMaid:AddVFX(Part)
        return Part
    end

    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack, sound)

    local ModelFX = VFXCreationForBasicStuff(Meshes.Model, UnitRootPartCFrame)
    timeManager:Emit(ModelFX)
    task.wait(0.6)

    local AuraSpawnCFrame = UnitRootPartCFrame * CFrame.new(0, 12, 4)
    local aura = VFXCreationForBasicStuff(Meshes.aura, AuraSpawnCFrame)
    timeManager:Emit(aura)
    aura.part.CFrame = CFrame.new(aura.part.Position, TargetPosition)

    local thread = task.spawn(function()
        local numberOfSpikes = 8
        local radius = 6
        local angleStep = math.rad(360 / numberOfSpikes)

        local function createIceSpike(angle)
            local offset = UnitRootPartCFrame.UpVector * (math.sin(angle) * radius)
                + UnitRootPartCFrame.RightVector * (math.cos(angle) * radius)
            local spawnPosition = AuraSpawnCFrame.Position + offset

            local Icespike1 = Meshes.IceSpike1:Clone()
            Icespike1.Parent = EffectsFolder
            VFXMaid:AddVFX(Icespike1)
            Icespike1.Part.CFrame = CFrame.new(spawnPosition, TargetPosition)

            local PartFX = VFXCreationForBasicStuff(Meshes.Part, Icespike1.Part.CFrame)
            timeManager:Emit(Icespike1.Part)
            timeManager:Emit(PartFX)

            TweenService:Create(Icespike1.Part, TweenInfo.new(0.95, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
                CFrame = Icespike1.Part.CFrame * CFrame.new(0, 0.3, 0.25)
            }):Play()
            TweenService:Create(Icespike1.S1, TweenInfo.new(0.1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
                Size = Vector3.new(0.78, 5.552, 0.78),
                Transparency = 0
            }):Play()
            TweenService:Create(
                Icespike1.S1.Beam.Beam127,
                TweenInfo.new(0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
                { Width1 = 2, Width0 = 0.6 }
            ):Play()

            task.wait(1)
            TweenService:Create(aura.part.Beam, TweenInfo.new(0.2), { Width1 = 0, Width0 = 0 }):Play()
            TweenService:Create(aura.part.Beam1, TweenInfo.new(0.2), { Width1 = 0, Width0 = 0 }):Play()

            local lookDir = Icespike1.Part.CFrame.LookVector
            local distance = (TargetPosition - Icespike1.Part.Position).Magnitude
            local straightPosition = Icespike1.Part.Position + (lookDir * distance)
            local rotationOnly = Icespike1.Part.CFrame - Icespike1.Part.Position

            local moveStraightTween =
                TweenService:Create(Icespike1.Part, TweenInfo.new(0.06, Enum.EasingStyle.Linear), {
                    CFrame = CFrame.new(straightPosition) * rotationOnly
                })
            moveStraightTween:Play()

            moveStraightTween.Completed:Connect(function()
                local randomOffset = Vector3.new(math.random(-5, 5), 0, math.random(-5, 5))
                local groundTarget = Vector3.new(
                    TargetPosition.X + randomOffset.X,
                    TargetPosition.Y - 1.3,
                    TargetPosition.Z + randomOffset.Z
                )

                local dropTween = TweenService:Create(
                    Icespike1.Part,
                    TweenInfo.new(0.04, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
                    { CFrame = CFrame.new(groundTarget) * rotationOnly }
                )
                dropTween:Play()

                VFXMaid:Add(dropTween.Completed:Connect(function()
                    local Part1 = VFXCreationForBasicStuff(Meshes.exp, Icespike1.Part.CFrame)
                    Part1.part.Rotation = Vector3.new(0, 0, 0)
                    timeManager:Emit(Part1)

                    for _, emitter in ipairs(Icespike1.S1:GetDescendants()) do
                        if emitter:IsA("ParticleEmitter") then
                            emitter.Enabled = false
                        end
                    end

                    if Utils.rocks then
                        Utils.rocks({
                            amount = 1,
                            minSideForce = 25,
                            maxSideForce = 35,
                            minYForce = 45,
                            maxYForce = 75,
                            minRotation = 5,
                            maxRotation = 10,
                            minSize = 0.5,
                            maxSize = 1.2,
                            filter = {},
                            transparency = 0,
                            position = Part1.part.Position,
                            tweenSizeTime = 0.1,
                            mass = 1,
                            radius = 1,
                            collide = true
                        })
                    end

                    TweenService:Create(Icespike1.S1, TweenInfo.new(0.2), { Size = Vector3.new() }):Play()
                    TweenService:Create(Icespike1.S1.Beam.Beam127, TweenInfo.new(0.5), { Width1 = 0, Width0 = 0 })
                        :Play()
                end))
            end)
        end

        for i = 0, numberOfSpikes - 1 do
            local spikeThread = task.spawn(function()
                createIceSpike(angleStep * i)
            end)
            VFXMaid:AddVFX(spikeThread)
            task.wait(0.05)
        end
    end)
    VFXMaid:AddVFX(thread)
end

return Skill
