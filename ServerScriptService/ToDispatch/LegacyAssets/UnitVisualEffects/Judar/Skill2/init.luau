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
    local TargetPosition = TargetRootPartCFrame.Position
    local VFXMaid = params.VFXMaid

    local function VFXCreationForBasicStuff(TheFX, CFrameset)
        local Part = TheFX:Clone()
        Part:PivotTo(CFrameset)
        Part.Parent = EffectsFolder
        VFXMaid:AddVFX(Part)
        return Part
    end

    local function ToggleParticles(Partt, Onff)
        timeManager:Toggle(Partt, Onff)
    end

    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill3, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack, sound)

    local ModelFX = VFXCreationForBasicStuff(Meshes.Model, UnitRootPartCFrame)
    timeManager:Emit(ModelFX)
    task.wait(0.85)

    local lightningThread = task.spawn(function()
        local lightning = VFXCreationForBasicStuff(Meshes.lightning, UnitRootPartCFrame)
        TweenService:Create(lightning.part.PointLight, TweenInfo.new(0.5), { Range = 16 }):Play()
        timeManager:Emit(lightning)

        local trail1 = VFXCreationForBasicStuff(Meshes.Trail1, UnitRootPartCFrame + Vector3.new(0, -2, 0))
        TweenService:Create(trail1, TweenInfo.new(0.5), {
            Position = trail1.Position + Vector3.new(0, 9, 0),
            Orientation = Vector3.new(0, 500, 0)
        }):Play()

        task.wait(0.5)

        local strikeThread = task.spawn(function()
            for i = 1, 8 do
                local strike = VFXCreationForBasicStuff(
                    Meshes.Model1,
                    UnitRootPartCFrame * CFrame.new(math.random(-18, 18), math.random(-1.2, -1.2), math.random(-18, 18))
                )
                strike.part.Orientation = Vector3.new()
                timeManager:Emit(strike)
                task.wait(0.175)
            end
        end)
        VFXMaid:AddVFX(strikeThread)

        TweenService:Create(lightning.part.PointLight, TweenInfo.new(0.5), { Range = 0 }):Play()
    end)
    VFXMaid:AddVFX(lightningThread)

    local AuraSpawnCFrame = UnitRootPartCFrame * CFrame.new(0, 4, 3)
    local aura = VFXCreationForBasicStuff(Meshes.aura, AuraSpawnCFrame)
    timeManager:Emit(aura)

    local auraThread = task.spawn(function()
        task.wait(2.5)
        TweenService:Create(aura.part.Beam, TweenInfo.new(0.2), { Width1 = 0, Width0 = 0 }):Play()
        TweenService:Create(aura.part.Beam1, TweenInfo.new(0.2), { Width1 = 0, Width0 = 0 }):Play()
    end)
    VFXMaid:AddVFX(auraThread)

    for i = 1, 6 do
        local radius, amount = 4, 4
        local angle = (i - 1) * (math.pi * 2 / amount)
        local offset = Vector3.new(math.cos(angle) * radius, math.sin(angle) * radius, 0)
        local spawnPos = AuraSpawnCFrame.Position
            + (AuraSpawnCFrame.RightVector * offset.X)
            + (AuraSpawnCFrame.UpVector * offset.Y)

        local ball = VFXCreationForBasicStuff(Meshes.ball, CFrame.lookAt(spawnPos, TargetPosition))
        timeManager:Emit(ball.emit)
        task.wait(0.075)

        local ballThread = task.spawn(function()
            task.wait(0.05)
            ToggleParticles(ball.root, true)

            task.wait(1.45)
            ToggleParticles(ball.en, true)

            task.wait(0.4)
            local targetPos = TargetRootPartCFrame * CFrame.new(math.random(-15, 15), -0.5, math.random(-15, 15))
            TweenService:Create(ball.root, TweenInfo.new(0.24, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
                CFrame = targetPos
            }):Play()

            task.wait(0.24)
            local emit1 = VFXCreationForBasicStuff(Meshes.emit1, ball.root.CFrame)
            emit1.part.Orientation = Vector3.new()
            timeManager:Emit(emit1)

            ToggleParticles(ball.root, false)
            ToggleParticles(ball.en, false)
        end)
        VFXMaid:AddVFX(ballThread)
    end
    task.wait(2)
end

return Skill
