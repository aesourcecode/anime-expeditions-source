local RunService = game:GetService("RunService")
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
    local TweenInfo = timeManager.TweenInfo
    local TweenService = timeManager.TweenService

    local VisualModel = unit:FindFirstChild("VisualModel") or unit
    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local UnitRootPartPosition = UnitRootPartCFrame.Position

    local TargetRootPartCFrame = params.TargetCFrame
    local TargetRootPartPosition = TargetRootPartCFrame.Position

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

    local Model = Meshes.atk4.Model:Clone()
    Model.Part.CFrame = UnitRootPartCFrame
    Model.Parent = EffectsFolder
    VFXMaid:AddVFX(Model, 6)
    timeManager:Emit(Model)

    task.wait(0.3)

    local LeftArm = VisualModel:FindFirstChild("Left Arm") or unit.PrimaryPart
    local bowmodel = Meshes.Bow:Clone()
    bowmodel.Parent = EffectsFolder
    Utils:Weld(bowmodel, LeftArm)
    timeManager:Emit(bowmodel)
    VFXMaid:AddVFX(bowmodel)

    local trail1 = Meshes.atk4.Trail1:Clone()
    trail1.Parent = EffectsFolder
    trail1.Position = UnitRootPartPosition + Vector3.new(0, -2, 0)
    VFXMaid:AddVFX(trail1, 4)
    TweenService:Create(trail1, TweenInfo.new(0.5), { Position = trail1.Position + Vector3.new(0, 6, 0) }):Play()
    TweenService:Create(trail1, TweenInfo.new(0.5), { Orientation = Vector3.new(0, 500, 0) }):Play()

    task.wait(0.3)
    local bow = Meshes.atk4.bow:Clone()
    bow.Part.CFrame = UnitRootPartCFrame * CFrame.new(0.466, 0, -0)
    bow.Parent = EffectsFolder
    VFXMaid:AddVFX(bow, 6)
    timeManager:Emit(bow)

    task.wait(0.7)
    local p0, p1 = bow.Part.Position, TargetRootPartPosition
    local cf = CFrame.lookAt(p0, p1)
    bow.Part.CFrame = cf
    TweenService:Create(bow.Part, TweenInfo.new(math.clamp((p0 - p1).Magnitude / 120, 0.05, 1)), {
        CFrame = CFrame.lookAt(p1, p1 + cf.LookVector)
    }):Play()

    local hit = Meshes.atk4:FindFirstChild("hit"):Clone()
    hit.CFrame = UnitRootPartCFrame
    hit.Parent = EffectsFolder
    VFXMaid:AddVFX(hit, 5)
    hit.CFrame = CFrame.new(hit.Position, TargetRootPartPosition)
    timeManager:Emit(hit)

    task.wait(0.1)
    local exp1 = Meshes.atk4.exp1:Clone()
    exp1.CFrame = bow.Part.CFrame
    exp1.Parent = EffectsFolder
    VFXMaid:AddVFX(exp1, 6)
    timeManager:Emit(exp1)

    local ChargeUp = Meshes.atk4.ChargeUp:Clone()
    ChargeUp.CFrame = TargetRootPartCFrame * CFrame.new(0, -1.2, 0)
    ChargeUp.Parent = EffectsFolder
    VFXMaid:AddVFX(ChargeUp, 6)
    timeManager:Emit(ChargeUp)

    local targetCFrames = {}
    for i = 1, 6 do
        local cf = TargetRootPartCFrame * CFrame.new(math.random(-22, 22), math.random(12, 22), math.random(-22, 22))
        table.insert(targetCFrames, cf)
    end

    local thread = task.spawn(function()
        for i = 1, 15 do
            task.wait(0.03)

            local destroco = Meshes.atk4.missil:Clone()
            destroco.CFrame = TargetRootPartCFrame * CFrame.new(math.random(-8, 8), -1.5, math.random(-8, 8))
            destroco.Parent = EffectsFolder
            VFXMaid:AddVFX(destroco, 2)

            local startPos = destroco.Position

            local targetCF = targetCFrames[((i - 1) % #targetCFrames) + 1]
            local enemypos = targetCF.Position

            local magnitude = (startPos - enemypos).Magnitude
            local LookAt = CFrame.new(startPos, enemypos)

            local Time = math.random(-45, 45) / 100
            local Time2 = math.random(-45, 45) / 100

            local thread = task.spawn(function()
                local duration = 0.3
                local startTime = timeManager.Time
                local elapsed = 0

                while elapsed < duration do
                    local step = elapsed / duration
                    destroco.CFrame = LookAt
                        * CFrame.new(
                            math.sin(math.rad(step * -180)) * (15 * Time),
                            math.sin(math.rad(step * 180)) * (5 * Time2),
                            -magnitude * step
                        )
                    elapsed += RunService.Heartbeat:Wait() * timeManager.Speed
                end

                destroco.CFrame = targetCF
            end)
            VFXMaid:AddVFX(thread)
        end
    end)
    VFXMaid:AddVFX(thread)

    task.wait(0.2)
    local trail2 = Meshes.atk4.Trail1:Clone()
    trail2.Parent = EffectsFolder
    trail2.Position = UnitRootPartPosition + Vector3.new(0, -2, 0)
    VFXMaid:AddVFX(trail2, 4)

    TweenService:Create(trail2, TweenInfo.new(0.5), { Position = trail2.Position + Vector3.new(0, 6, 0) }):Play()

    TweenService:Create(trail2, TweenInfo.new(0.5), { Orientation = Vector3.new(0, 500, 0) }):Play()

    local thread = task.spawn(function()
        for i, targetCF in ipairs(targetCFrames) do
            task.wait(0.15)

            local nested = task.spawn(function()
                local spear = Meshes.atk4.spear:Clone()
                spear.Parent = EffectsFolder
                VFXMaid:AddVFX(spear, 5)

                local part = spear.Part
                part.CFrame = targetCF

                timeManager:Emit(spear)

                part.CFrame = CFrame.new(part.Position, TargetRootPartPosition)

                task.wait()

                local hit = Meshes.atk4.hit1:Clone()
                hit.CFrame = targetCF
                hit.Parent = EffectsFolder
                VFXMaid:AddVFX(hit, 5)

                hit.CFrame = CFrame.new(hit.Position, TargetRootPartPosition)

                TweenService:Create(part, TweenInfo.new(0.475, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
                    CFrame = part.CFrame * CFrame.new(0, math.random(3, 6), 0)
                }):Play()

                task.wait(0.5)
                timeManager:Emit(hit)

                local rotationOnly = part.CFrame - part.Position
                local goalCFrame = CFrame.new(TargetRootPartPosition) * rotationOnly

                local tween =
                    TweenService:Create(part, TweenInfo.new(0.1, Enum.EasingStyle.Linear), { CFrame = goalCFrame })

                tween:Play()
                tween.Completed:Wait()

                local exp = Meshes.atk4.exp:Clone()
                exp.CFrame = TargetRootPartCFrame * CFrame.new(0, -1, 0)
                exp.Parent = EffectsFolder
                VFXMaid:AddVFX(exp, 5)

                timeManager:Emit(exp)
                timeManager:ToggleParticles(spear, false)
            end)
            VFXMaid:AddVFX(nested)
        end
    end)
    VFXMaid:AddVFX(thread)
    task.wait(2)
end

return Skill
