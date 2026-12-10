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

local function rand(min, max)
    return math.random() * (max - min) + min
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
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Atk4, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(sound, animationTrack)

    local Model = Meshes.atk4.Model:Clone()
    Model.Part.CFrame = rt.CFrame
    Model.Parent = effectsfolder
    VFXMaid:Add(Model)
    timeManager:Emit(Model)

    task.wait(0.3)
    local trail1 = Meshes.atk4.Trail1:Clone()
    trail1.Parent = effectsfolder
    trail1.Position = rt.Position + Vector3.new(0, -2, 0)
    VFXMaid:Add(trail1)
    TweenService:Create(trail1, TweenInfo.new(0.5), { Position = trail1.Position + Vector3.new(0, 6, 0) }):Play()
    TweenService:Create(trail1, TweenInfo.new(0.5), { Orientation = Vector3.new(0, 500, 0) }):Play()

    task.wait(0.3)

    local bow = Meshes.atk4.bow:Clone()
    bow.Part.CFrame = rt.CFrame * CFrame.new(0.466, 0, -0)
    bow.Parent = effectsfolder
    VFXMaid:Add(bow)
    timeManager:Emit(bow)
    task.wait(0.7)

    local p0, p1 = bow.Part.Position, TargetRootPartCFrame.Position
    local cf = CFrame.lookAt(p0, p1)

    bow.Part.CFrame = cf

    TweenService:Create(bow.Part, TweenInfo.new(math.clamp((p0 - p1).Magnitude / 120, 0.05, 1)), {
        CFrame = CFrame.lookAt(p1, p1 + cf.LookVector)
    }):Play()

    local hit = Meshes.atk4:FindFirstChild("hit"):Clone()
    hit.CFrame = rt.CFrame
    hit.Parent = effectsfolder
    VFXMaid:Add(hit)
    hit.CFrame = CFrame.new(hit.Position, TargetRootPartCFrame.Position)

    task.wait(0.1)

    local ChargeUp = Meshes.atk4.ChargeUp:Clone()
    ChargeUp.CFrame = TargetRootPartCFrame * CFrame.new(0, -1.2, 0)
    ChargeUp.Parent = effectsfolder
    VFXMaid:Add(ChargeUp)
    timeManager:Emit(ChargeUp)
    local targetCFrames = {}

    for i = 1, 6 do
        local cf = TargetRootPartCFrame * CFrame.new(math.random(-22, 22), math.random(12, 22), math.random(-22, 22))
        table.insert(targetCFrames, cf)
    end

    VFXMaid:Add(task.spawn(function()
        for i = 1, 15 do
            task.wait(0.03)

            local destroco = Meshes.atk4.missil:Clone()
            destroco.CFrame = TargetRootPartCFrame * CFrame.new(math.random(-8, 8), -1.5, math.random(-8, 8))
            destroco.Parent = effectsfolder
            VFXMaid:Add(destroco)
            local startPos = destroco.Position

            local targetCF = targetCFrames[((i - 1) % #targetCFrames) + 1]
            local enemypos = targetCF.Position

            local magnitude = (startPos - enemypos).Magnitude
            local Step = 25

            local LookAt = CFrame.new(startPos, enemypos)

            local Time = math.random(-45, 45) / 100
            local Time2 = math.random(-45, 45) / 100

            VFXMaid:Add(task.spawn(function()
                local startTime = timeManager.Time
                while true do
                    local s = math.min((timeManager.Time - startTime) * 60, Step)
                    destroco.CFrame = LookAt
                        * CFrame.new(
                            math.sin(math.rad(s * -(180 / Step))) * (15 * Time),
                            math.sin(math.rad(s * (180 / Step))) * (5 * Time2),
                            -(magnitude / Step) * s
                        )

                    task.wait()
                    if s >= Step then
                        break
                    end
                end
                destroco.CFrame = targetCF
            end))
        end
    end))

    local exp1 = Meshes.atk4.Move4ReworkFloorUp:Clone()
    exp1:PivotTo(TargetRootPartCFrame)
    exp1.Parent = effectsfolder
    VFXMaid:Add(exp1)
    timeManager:TrackParticles(exp1)

    timeManager:GetParticles():AbsoluteEmit(exp1)

    local trail2 = Meshes.atk4.Trail1:Clone()
    trail2.Parent = effectsfolder
    trail2.Position = rt.Position + Vector3.new(0, -2, 0)
    VFXMaid:Add(trail2)

    TweenService:Create(trail2, TweenInfo.new(0.5), { Position = trail2.Position + Vector3.new(0, 6, 0) }):Play()

    TweenService:Create(trail2, TweenInfo.new(0.5), { Orientation = Vector3.new(0, 500, 0) }):Play()

    VFXMaid:Add(task.spawn(function()
        for i, targetCF in ipairs(targetCFrames) do
            task.wait(0.1)

            VFXMaid:Add(task.spawn(function()
                local spear = Meshes.atk4.spear:Clone()
                spear.Parent = effectsfolder
                VFXMaid:Add(spear)

                local part = spear.Part
                part.CFrame = targetCF

                timeManager:Emit(spear)

                part.CFrame = CFrame.new(part.Position, TargetRootPartCFrame.Position)

                task.wait()

                local hit = Meshes.atk4.hit1:Clone()
                hit.CFrame = targetCF
                hit.Parent = effectsfolder
                VFXMaid:Add(hit)

                hit.CFrame = CFrame.new(hit.Position, TargetRootPartCFrame.Position)

                TweenService:Create(part, TweenInfo.new(0.475, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
                    CFrame = part.CFrame * CFrame.new(0, math.random(3, 6), 0)
                }):Play()

                task.wait(0.5)
                VFXMaid:Add(hit)

                local rotationOnly = part.CFrame - part.Position
                local goalCFrame = CFrame.new(TargetRootPartCFrame.Position) * rotationOnly
                    + Vector3.new(math.random(-10, 10), 0, math.random(-10, 10))

                local tween =
                    TweenService:Create(part, TweenInfo.new(0.1, Enum.EasingStyle.Linear), { CFrame = goalCFrame })

                tween:Play()
                tween.Completed:Wait()

                local pos = part.CFrame
                local exp = Meshes.atk4.ExplosionImpact1:Clone()
                local ScaleRandom = math.random(600, 2555) / 1000
                exp:ScaleTo(ScaleRandom)
                exp.ExplosionImpact1.CFrame = goalCFrame
                exp.Parent = effectsfolder
                VFXMaid:Add(exp)

                timeManager:Emit(exp)
                timeManager:ToggleParticles(spear, false)
            end))
        end
    end))
    task.wait(0.5 + (0.1 * #targetCFrames))
end

return Skill
