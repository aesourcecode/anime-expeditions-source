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

function Bezier(t, p0, p1, p2)
    return (1 - t) ^ 2 * p0 + 2 * (1 - t) * t * p1 + t ^ 2 * p2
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

    local RT = unit.HumanoidRootPart
    local SavedDirection = RT.CFrame.LookVector

    local function VFXCreationForBasicStuff(TheFX, CFrameset, Parent)
        local Part = TheFX:Clone()
        Part:PivotTo(CFrameset)

        if Parent then
            Part.Parent = Parent
        else
            Part.Parent = EffectsFolder
        end
        timeManager:GetParticles():AbsoluteSetTimescale(Part, timeManager.Speed, 1, true)

        VFXMaid:Add(Part)
        return Part
    end

    local Rarm = unit["Right Arm"]
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Animation, Enum.AnimationPriority.Action, false)
    local sound = timeManager:PlaySound(RT, Sounds:FindFirstChildOfClass("Sound"), true)
    VFXMaid:GiveTasks(animationTrack, sound)

    local spawnCFrame = UnitRootPartCFrame * CFrame.new(-0.694, -0.158, -2.571)
    local intBallOffset = (
        Rarm.CFrame
        * CFrame.new(0, -0.8, 0)
        * CFrame.Angles(math.rad(145.227), math.rad(0), math.rad(75.139))
    )
    local fireBallOffset = (Rarm.CFrame * CFrame.new(0, -0.6, 0))
    local intlocal
    fireBallOffset = (Rarm.CFrame * CFrame.new(0, -0.6, 0))
    local initialBall = VFXCreationForBasicStuff(Meshes.Upstartup, intBallOffset)
    local firstImpact = VFXCreationForBasicStuff(Meshes.Impactspawn, UnitRootPartCFrame)

    local fireBallEmit = VFXCreationForBasicStuff(Meshes.Staticexisting, fireBallOffset)
    local fireBallEnable = VFXCreationForBasicStuff(Meshes.StaticexistingEnable, spawnCFrame)

    local launchImpact = VFXCreationForBasicStuff(Meshes.Fulllaunchimpact, UnitRootPartCFrame)
    local Boom = VFXCreationForBasicStuff(Meshes.Boom, TargetRootPartCFrame * CFrame.new(0, -1.5, 0))

    local weld1 = Instance.new("WeldConstraint")
    weld1.Part0 = Rarm
    weld1.Part1 = initialBall.Root
    weld1.Parent = initialBall.Root

    local weld2 = Instance.new("WeldConstraint")
    weld2.Part0 = Rarm
    weld2.Part1 = fireBallEmit.Root
    weld2.Parent = fireBallEmit.Root

    task.wait(0.133)
    task.wait(0.3)

    timeManager:GetParticles():AbsoluteEmit(firstImpact)
    timeManager:GetParticles():AbsoluteEmit(fireBallEmit)

    task.wait(0.584)
    timeManager:GetParticles():AbsoluteEmit(launchImpact)
    timeManager:GetParticles():AbsoluteEmit(fireBallEnable)
    timeManager:GetParticles():AbsoluteEnable(fireBallEnable)

    local startPos = spawnCFrame.Position
    local endPos = TargetPosition
    local middle = (startPos + endPos) / 2
    local controlPoint = middle + Vector3.new(0, 0.8, 0)

    local projectileSpeed = 80

    local curveLength = BezierLength(startPos, controlPoint, endPos, 25)

    local distanceTravelled = 0

    local connection
    connection = RunService.Heartbeat:Connect(function(dt)
        distanceTravelled += projectileSpeed * dt * timeManager.Speed

        local t = math.clamp(distanceTravelled / curveLength, 0, 1)

        local bezierPos = Bezier(t, startPos, controlPoint, endPos)

        local nextT = math.clamp(t + 0.02, 0, 1)
        local nextPos = Bezier(nextT, startPos, controlPoint, endPos)

        fireBallEnable:PivotTo(CFrame.lookAt(bezierPos, nextPos))

        if t >= 1 then
            connection:Disconnect()

            fireBallEnable:Destroy()

            timeManager:GetParticles():AbsoluteEmit(Boom)
        end
    end)
    VFXMaid:Add(connection)
end

return Skill
