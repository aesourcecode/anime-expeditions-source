-- Trunks energy bullets
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Types = require(Shared:WaitForChild("Types"))

local function Bezier(t, a, b, c)
    local ab = a:Lerp(b, t)
    local bc = b:Lerp(c, t)
    return ab:Lerp(bc, t)
end

-- Skill
local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local TweenInfo = timeManager.TweenInfo
    local TweenService = timeManager.TweenService
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame
    local TargetPosition = TargetRootPartCFrame.Position
    local VFXMaid = params.VFXMaid
    local rt = unit:WaitForChild("HumanoidRootPart")
    local rArm = unit:WaitForChild("Right Arm")
    local lArm = unit:WaitForChild("Left Arm")
    local jumpHeight = { CFrame = rt.CFrame * CFrame.new(0, 8, 5) }
    local jumpTween =
        TweenService:Create(rt, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), jumpHeight)
    local startingPoint = rt.CFrame
    local returnTween =
        TweenService:Create(rt, TweenInfo.new(0.05, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
            CFrame = startingPoint
        })
    VFXMaid:Add(jumpTween)
    VFXMaid:Add(returnTween)

    local function KiAttachmentCreate(part, name, position)
        local attachment = part:FindFirstChild(name)

        if not attachment then
            attachment = Instance.new("Attachment")
            attachment.Name = name
            attachment.Position = position
            attachment.Parent = part
        end
        VFXMaid:Add(attachment)
        return attachment
    end

    local rH = KiAttachmentCreate(rArm, "KiAttachmentR", Vector3.new(0, -1, 0))
    local lH = KiAttachmentCreate(lArm, "KiAttachmentL", Vector3.new(0, -1, 0))

    local rng = Random.new()

    local function VFXCreationForBasicStuff(TheFX, CFrameset, Parent)
        local Part = TheFX:Clone()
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

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill2, Enum.AnimationPriority.Action, false)
    VFXMaid:GiveTasks(animationTrack)

    local soundInstance = Sounds:FindFirstChildOfClass("Sound")
    if soundInstance then
        local sound = timeManager:PlaySound(unit.PrimaryPart, soundInstance, true)
        VFXMaid:GiveTasks(sound)
    end

    local Jump = VFXCreationForBasicStuff(Meshes.Jump, rt.CFrame)
    local previousTime = 0
    local LaunchTimings = {
        1,
        1.1,
        1.2,
        1.3,
        1.4,
        1.5,
        1.6,
        1.7,
        1.8,
        1.9,
        2,
        2.1,
        2.2,
        2.3,
        2.4,
        2.517
    }

    local jumptweenthread = task.spawn(function()
        task.wait(0.367)
        timeManager:GetParticles():AbsoluteEmit(Jump)
        jumpTween:Play()
    end)
    VFXMaid:Add(jumptweenthread)

    local launchThread = task.spawn(function()
        for i, timing in ipairs(LaunchTimings) do
            task.wait(timing - previousTime)
            previousTime = timing

            local vfxthreadorbs = task.spawn(function()
                local grip = (i % 2 == 0) and lH or rH
                local spawnCF = grip.WorldCFrame
                local kiOffset = Vector3.new(math.random(-6, 6), math.random(-4, 6), math.random(-6, 6))

                local startCF = spawnCF
                local startPos = startCF.Position

                local pointA = startPos
                local pointC = TargetPosition
                    + Vector3.new(rng:NextNumber(-3.5, 3.5), -1.5, (rng:NextNumber(-3.5, 3.5)))
                local pointB = startPos + (rt.CFrame.LookVector * math.random(6, 12)) + kiOffset

                local Activate = VFXCreationForBasicStuff(Meshes.Launch, spawnCF)
                local Fire = VFXCreationForBasicStuff(Meshes.Orb, spawnCF)
                local smallImpact = VFXCreationForBasicStuff(Meshes.Boom, CFrame.new(pointC))

                local magnitude = (Fire:GetPivot().Position.Magnitude / 25)

                timeManager:GetParticles():AbsoluteEmit(Activate)
                timeManager:GetParticles():AbsoluteEnable(Fire)

                for d = 0, 1, 0.10 do
                    local pos = Bezier(d, pointA, pointB, pointC)

                    Fire:PivotTo(CFrame.new(pos))

                    task.wait(0.01)
                end

                Fire:PivotTo(CFrame.new(pointC))

                Fire:Destroy()
                timeManager:GetParticles():AbsoluteEmit(smallImpact)

                if i == 16 then
                    local bigImpact = VFXCreationForBasicStuff(Meshes.bigImpact, CFrame.new(pointC))
                    local Tp1 = VFXCreationForBasicStuff(Meshes.Tp1, rt.CFrame)
                    local Tp2 = VFXCreationForBasicStuff(Meshes.Tp1, UnitRootPartCFrame)

                    timeManager:GetParticles():AbsoluteEmit(bigImpact)

                    timeManager:GetParticles():AbsoluteEmit(Tp1)
                    returnTween:Play()

                    task.wait(0.06)
                    timeManager:GetParticles():AbsoluteEmit(Tp2)
                end
            end)
            VFXMaid:Add(vfxthreadorbs)
        end
    end)
    VFXMaid:Add(launchThread)

    task.wait(3.5)
end

return Skill

-- 0.367, 1, 1.1, 1.2, 1.3, 1.4, 1.5, 1.6, 1.7, 1.8, 1.9, 2, 2.1, 2.2, 2.3, 2.4, 2.517,
-- 3.1

-- adjust sizes, check anchors, fix jump
