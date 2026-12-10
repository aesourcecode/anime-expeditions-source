-- Trunks energy bomb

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

local function Bezier(t, a, b, c)
    local ab = a:Lerp(b, t)
    local bc = b:Lerp(c, t)
    return ab:Lerp(bc, t)
end

function BezierLength(p0, p1, p2, segments)
    local length = 0
    local previous = p0

    for i = 1, segments do
        local t = i / segments
        local point = Bezier(t, p0, p1, p2)

        length += (point - previous).Magnitude
        previous = point
    end

    return length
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
    local torso = unit:WaitForChild("Torso")
    local startingPoint = torso.CFrame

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

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action, false)
    VFXMaid:GiveTasks(animationTrack)

    local soundInstance = Sounds:FindFirstChildOfClass("Sound")
    if soundInstance then
        local sound = timeManager:PlaySound(unit.PrimaryPart, soundInstance, true)
        VFXMaid:GiveTasks(sound)
    end

    local ballOffset = CFrame.new(-0.049, 0.305, -2.307)

    local returnPoint = rt.CFrame

    task.wait(0.217)
    local Jump = VFXCreationForBasicStuff(Meshes.Jump, UnitRootPartCFrame * CFrame.new(0, -1.5, 0))
    timeManager:GetParticles():AbsoluteEmit(Jump)
    local riseTween = TweenService:Create(rt, TweenInfo.new(0.05, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
        CFrame = CFrame.lookAt(
            (rt.CFrame + Vector3.new(0, 7, 0)).Position + (rt.CFrame.LookVector * 6),
            TargetRootPartCFrame.Position
        )
    })
    VFXMaid:Add(riseTween)
    riseTween:Play()

    task.wait(0.330)
    local orbCharge = VFXCreationForBasicStuff(Meshes.ChargeBall, torso.CFrame)
    timeManager:GetParticles():AbsoluteEmit(orbCharge)

    task.wait(1.35)
    local ballImpact = VFXCreationForBasicStuff(Meshes.BurstEmit, torso.CFrame)
    local orb = VFXCreationForBasicStuff(Meshes.Orb, torso.CFrame * ballOffset)
    timeManager:GetParticles():AbsoluteEmit(ballImpact)
    timeManager:GetParticles():AbsoluteEmit(orb)
    timeManager:GetParticles():AbsoluteEnable(orb)

    VFXMaid:Add(task.delay(0.2, function()
        local returnTween =
            TweenService:Create(rt, TweenInfo.new(0.8, Enum.EasingStyle.Quart), { CFrame = returnPoint })
        VFXMaid:Add(returnTween)
        returnTween:Play()
    end))

    local startPos = orb:GetPivot().Position
    local endPos = TargetPosition + Vector3.new(0, -1.5, 0)

    local middle = (startPos + endPos) / 2

    local controlPoint = middle + Vector3.new(math.random(-4, 4), math.random(2, 8), math.random(-4, 4))

    local curveLength = BezierLength(startPos, controlPoint, endPos, 25)

    local distanceTravelled = 0
    local projectileSpeed = 80

    local connection
    connection = RunService.Heartbeat:Connect(function(dt)
        distanceTravelled += projectileSpeed * dt * timeManager.Speed

        local t = math.clamp(distanceTravelled / curveLength, 0, 1)

        local bezierPos = Bezier(t, startPos, controlPoint, endPos)

        local nextT = math.clamp(t + 0.02, 0, 1)
        local nextPos = Bezier(nextT, startPos, controlPoint, endPos)

        orb:PivotTo(CFrame.lookAt(bezierPos, nextPos))

        if t >= 1 then
            connection:Disconnect()

            local boom = VFXCreationForBasicStuff(Meshes.Explosion, TargetRootPartCFrame * CFrame.new(0, -1.5, 0))
            timeManager:GetParticles():AbsoluteEmit(boom)

            orb:Destroy()
        end
    end)
    VFXMaid:Add(connection)

    task.wait(1.5)
end

return Skill

-- 0.217, 0.550, 1.900,
