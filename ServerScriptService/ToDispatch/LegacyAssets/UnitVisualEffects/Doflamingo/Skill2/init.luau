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

local function rand(min, max)
    return math.random() * (max - min) + min
end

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

    local VFXTemplate = Meshes.effect:Clone()
    VFXTemplate.Parent = EffectsFolder
    VFXMaid:AddVFX(VFXTemplate)

    local function createBirdCage(centerCFrame, radius, skyHeight, beamCount)
        local folder = Instance.new("Folder")
        folder.Name = "BirdCage"
        folder.Parent = EffectsFolder
        VFXMaid:AddVFX(folder)

        local centerPart = Instance.new("Part")
        centerPart.Anchored = true
        centerPart.CanCollide = false
        centerPart.Transparency = 1
        centerPart.CFrame = centerCFrame
        centerPart.Parent = folder

        local beams, bottomAttachments, topAttachments = {}, {}, {}
        local angleStep = (math.pi * 2) / beamCount

        local _dropInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        local _curveInfo = TweenInfo.new(0.55)
        local _implodeInfo = TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

        local fadeInfo = TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
        local fadeOutInfo = TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.In)

        for i = 1, beamCount do
            local baseAngle = i * angleStep
            local currentAngle = baseAngle
            local currentRadius = radius

            local offset = Vector3.new(math.cos(baseAngle) * radius, 0, math.sin(baseAngle) * radius)

            local bottomAtt = Instance.new("Attachment")
            bottomAtt.Position = offset
            bottomAtt.Parent = centerPart

            -- FIX: give bottom proper orientation
            local baseTangent = Vector3.new(-math.sin(baseAngle), 0, math.cos(baseAngle))
            bottomAtt.CFrame = CFrame.lookAt(bottomAtt.Position, bottomAtt.Position + baseTangent)

            table.insert(bottomAttachments, bottomAtt)

            local topAtt = Instance.new("Attachment")
            topAtt.Position = offset + Vector3.new(0, skyHeight, 0)
            topAtt.Parent = centerPart
            table.insert(topAttachments, topAtt)

            local tempVFX = VFXTemplate:Clone()
            for _, child in tempVFX:GetChildren() do
                if child:IsA("ParticleEmitter") then
                    child.Parent = bottomAtt
                end
            end
            tempVFX:Destroy()

            local beam = Instance.new("Beam")
            beam.Attachment0 = bottomAtt
            beam.Attachment1 = topAtt
            beam.Segments = 25
            beam.Transparency = NumberSequence.new(0)
            beam.FaceCamera = true

            beam.CurveSize0 = 0 --radius
            beam.CurveSize1 = 0 ---radius

            beam.Parent = centerPart
            table.insert(beams, beam)

            beam.Width0, beam.Width1 = 0, 0
            TweenService:Create(beam, fadeOutInfo, { Width0 = 0.12, Width1 = 0.12 }):Play()

            local thread = task.spawn(function()
                local duration = 0.6
                local t = 0

                local bottomAngle = baseAngle
                local bottomRadius = radius * 1.8 -- wider orbit
                local bottomSpeed = 0.4 -- slower rotation

                local nestedThread = task.spawn(function()
                    while t < duration do
                        local dt = RunService.Heartbeat:Wait() * timeManager:GetCurrentSpeed()
                        t += dt

                        local alpha = t / duration
                        currentRadius = radius * (1 - alpha)
                        currentAngle += dt * 10

                        -- TOP (unchanged behavior)
                        local x = math.cos(currentAngle) * currentRadius
                        local z = math.sin(currentAngle) * currentRadius
                        local pos = Vector3.new(x, skyHeight, z)

                        local tangent = Vector3.new(-math.sin(currentAngle), 0, math.cos(currentAngle))
                        topAtt.CFrame = CFrame.lookAt(pos, pos + tangent)

                        local curve = currentRadius * 1.5
                        beam.CurveSize0 = -curve
                        beam.CurveSize1 = curve
                        bottomAngle += dt * (10 * bottomSpeed)

                        local bx = math.cos(bottomAngle) * bottomRadius
                        local bz = math.sin(bottomAngle) * bottomRadius

                        local bottomPos = Vector3.new(bx, 0, bz)

                        local bottomTangent = Vector3.new(-math.sin(bottomAngle), 0, math.cos(bottomAngle))
                        bottomAtt.CFrame = CFrame.lookAt(bottomPos, bottomPos + bottomTangent)
                    end

                    topAtt.CFrame = CFrame.new(0, skyHeight, 0)
                end)
                VFXMaid:Add(nestedThread)

                task.wait(duration)

                TweenService:Create(beam, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.InOut), {
                    CurveSize0 = 0,
                    CurveSize1 = 0
                }):Play()

                TweenService:Create(topAtt, TweenInfo.new(0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
                    Position = Vector3.new(0, 0, 0)
                }):Play()

                -- TweenService:Create(bottomAtt, TweenInfo.new(0.4,
                -- Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position =
                -- Vector3.new(0, 0, 0) }):Play()
            end)

            VFXMaid:Add(thread)
        end

        --  FX
        local slashs = Meshes.slashs:Clone()
        slashs.root.CFrame = centerCFrame
        slashs.Parent = EffectsFolder
        timeManager:ToggleParticles(slashs, true)
        VFXMaid:AddVFX(slashs)

        local emit1 = Meshes.emit1:Clone()
        emit1.part.CFrame = centerCFrame
        emit1.Parent = EffectsFolder
        VFXMaid:AddVFX(emit1)

        -- Cage Explosion
        for i = 1, beamCount do
            timeManager:Emit(bottomAttachments[i])
            timeManager:ToggleParticles(bottomAttachments[i], true)

            -- TweenService:Create(bottomAttachments[i], implodeInfo, {Position =
            -- Vector3.zero}):Play() TweenService:Create(topAttachments[i], implodeInfo,
            -- {Position = Vector3.new(0, skyHeight, 0)}):Play()
        end

        TweenService:Create(slashs.aa, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Size = Vector3.new(0, 25, 0)
        }):Play()

        task.wait(0.6)
        -- Fade out beams

        for i = 1, beamCount do
            timeManager:ToggleParticles(bottomAttachments[i], false)
            TweenService:Create(beams[i], fadeInfo, { Width0 = 0, Width1 = 0 }):Play()
        end

        task.wait(0.4)
        slashs.aa.emit:Emit(10)
        timeManager:Emit(emit1)
        timeManager:ToggleParticles(slashs, false)

        task.wait(1)
    end

    local targetCFrame = TargetRootPartCFrame * CFrame.new(0, -1.2, 0)
    task.wait(0.2)
    createBirdCage(targetCFrame, 5, 20, 20)
end

return Skill
