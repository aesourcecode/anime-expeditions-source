-- Cell destructo disks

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

local function Bezier(t, p0, p1, p2)
    return (1 - t) ^ 2 * p0 + 2 * (1 - t) * t * p1 + t ^ 2 * p2
end

local Skill = {}

-- Skill
function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local TweenInfo = timeManager.TweenInfo
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame
    local TargetPosition = TargetRootPartCFrame.Position
    local VFXMaid = params.VFXMaid

    local Rarm = unit:WaitForChild("Right Arm")
    local Larm = unit:WaitForChild("Left Arm")

    local RGrip = Rarm:WaitForChild("RightGripAttachment")
    local LGrip = Larm:WaitForChild("LeftGripAttachment")

    local function WeldModelParts(model)
        local primary = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
        if not primary then
            return
        end

        for _, part in ipairs(model:GetDescendants()) do
            if part:IsA("BasePart") and part ~= primary then
                local weld = Instance.new("WeldConstraint")
                weld.Part0 = primary
                weld.Part1 = part
                weld.Parent = part

                part.Anchored = false
            end
        end
        primary.Anchored = true
    end

    local function VFXCreationForBasicStuff(TheFX, CFrameset, Parent)
        local Part = TheFX:Clone()
        WeldModelParts(Part)
        Part:PivotTo(CFrameset)

        if Parent then
            Part.Parent = Parent
        else
            Part.Parent = EffectsFolder
        end
        timeManager:TrackParticles(Part)
        VFXMaid:Add(Part)
        return Part
    end

    local function ScaleModel(model, startScale, endScale, duration, onComplete)
        local elapsed = 0

        model:ScaleTo(startScale)

        local scaleConnection
        scaleConnection = RunService.Heartbeat:Connect(function(dt)
            elapsed += dt * timeManager.Speed

            if not model or not model.Parent then
                scaleConnection:Disconnect()
                return
            end

            local alpha = math.clamp(elapsed / duration, 0, 1)

            local eased = 1 - (1 - alpha) ^ 2
            model:ScaleTo(startScale + (endScale - startScale) * eased)

            if alpha >= 1 then
                scaleConnection:Disconnect()
                if onComplete then
                    onComplete()
                end
            end
        end)

        VFXMaid:Add(scaleConnection)
        return scaleConnection
    end

    local function LaunchDisk(disk, startCF, sideDirection, launchMesh)
        local startPos = startCF.Position

        local arcEnd = startPos + sideDirection * 1.5 + UnitRootPartCFrame.LookVector * 8

        local controlPoint = startPos + sideDirection * 2 + Vector3.new(0, 1, 0) + UnitRootPartCFrame.LookVector * 3

        local baseScale = disk:GetScale()

        ScaleModel(disk, baseScale * 0.2, baseScale, 0.2)

        local duration = 0.25
        local elapsed = 0

        local curveConnection
        curveConnection = RunService.Heartbeat:Connect(function(dt)
            elapsed += dt * timeManager.Speed

            local t = math.clamp(elapsed / duration, 0, 1)

            local pos = Bezier(t, startPos, controlPoint, arcEnd)
            if t < 1 then
                local nextPos = Bezier(math.min(t + 0.02, 1), startPos, controlPoint, arcEnd)
                disk:PivotTo(CFrame.lookAt(pos, nextPos))
            end
            if t >= 1 then
                local finalRotation = disk:GetPivot() - disk:GetPivot().Position
                curveConnection:Disconnect()

                local travelTime = 0.5
                local travelled = 0
                local forwardConnection

                local shrinkStarted = false

                forwardConnection = RunService.Heartbeat:Connect(function(dt)
                    travelled += dt * timeManager.Speed

                    if not disk or not disk.Parent then
                        forwardConnection:Disconnect()
                        return
                    end

                    if not shrinkStarted and travelled >= travelTime * 0.8 then
                        shrinkStarted = true

                        local launchFX = VFXCreationForBasicStuff(launchMesh, disk:GetPivot())
                        timeManager:GetParticles():AbsoluteEmit(launchFX)

                        local currentScale = disk:GetScale()
                        ScaleModel(disk, currentScale, currentScale * 0.3, 0.25, function()
                            if forwardConnection then
                                forwardConnection:Disconnect()
                            end
                            disk:Destroy()
                        end)
                    end

                    local currentPos = disk:GetPivot().Position
                    local newPos = currentPos + UnitRootPartCFrame.LookVector * 80 * dt

                    disk:PivotTo(CFrame.new(newPos) * finalRotation)
                end)
                VFXMaid:Add(forwardConnection)
            end
        end)
        VFXMaid:Add(curveConnection)
    end

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill3, Enum.AnimationPriority.Action, false)
    VFXMaid:GiveTasks(animationTrack)

    local soundInstance = Sounds:FindFirstChildOfClass("Sound")
    if soundInstance then
        local sound = timeManager:PlaySound(unit.PrimaryPart, soundInstance, true)
        VFXMaid:GiveTasks(sound)
    end

    local function CreateHeldDisk(arm, grip)
        local disk = VFXCreationForBasicStuff(Meshes.Disco, grip.WorldCFrame)

        local weld = Instance.new("WeldConstraint")
        weld.Part0 = arm
        weld.Part1 = disk.PrimaryPart
        weld.Parent = disk.PrimaryPart
        disk.PrimaryPart.Anchored = false

        local baseScale = disk:GetScale()
        ScaleModel(disk, baseScale * 0.05, baseScale, 0.3)

        return disk
    end

    local leftHeldDisk = CreateHeldDisk(Larm, LGrip)
    local rightHeldDisk = CreateHeldDisk(Rarm, RGrip)

    task.wait(0.333)

    timeManager:GetParticles():AbsoluteEmit(leftHeldDisk)
    timeManager:GetParticles():AbsoluteEmit(rightHeldDisk)

    task.wait(0.964)

    local rightSpawnCF = RGrip.WorldCFrame
    timeManager:GetParticles():Enable(rightHeldDisk, false)

    local rightDisk = VFXCreationForBasicStuff(Meshes["Disco full"], rightSpawnCF)
    timeManager:GetParticles():AbsoluteEmit(rightDisk)
    timeManager:GetParticles():AbsoluteEnable(rightDisk)
    LaunchDisk(rightDisk, rightSpawnCF, -UnitRootPartCFrame.RightVector, Meshes.DiskLaunchRight)

    task.wait(0.467)

    local leftSpawnCF = LGrip.WorldCFrame
    timeManager:GetParticles():Enable(leftHeldDisk, false)

    local leftDisk = VFXCreationForBasicStuff(Meshes["Disco full"], leftSpawnCF)
    timeManager:GetParticles():AbsoluteEmit(leftDisk)
    timeManager:GetParticles():AbsoluteEnable(leftDisk)
    LaunchDisk(leftDisk, leftSpawnCF, UnitRootPartCFrame.RightVector, Meshes.DiskLaunchLeft)

    task.wait(1.5)
end

return Skill
