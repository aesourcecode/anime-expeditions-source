-- Cell red ball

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
    local TweenService = timeManager.TweenService
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame
    local TargetPosition = TargetRootPartCFrame.Position
    local VFXMaid = params.VFXMaid

    local headPart = unit:WaitForChild("Head")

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

    local explosion = VFXCreationForBasicStuff(Meshes.Impact, TargetRootPartCFrame * CFrame.new(0, -1.5, 0))
    local explosionEnd = VFXCreationForBasicStuff(Meshes.Impactsquared, TargetRootPartCFrame * CFrame.new(0, -1.5, 0))

    local RT = unit.PrimaryPart
    local returnPoint = RT.CFrame

    local tween = TweenService:Create(RT, TweenInfo.new(1, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
        CFrame = CFrame.lookAt(
            (RT.CFrame + Vector3.new(0, 7, 0)).Position + (RT.CFrame.LookVector * 6),
            TargetRootPartCFrame.Position
        )
    })
    tween:Play()
    VFXMaid:Add(tween)
    task.wait(0.667)

    local ballCharge = VFXCreationForBasicStuff(Meshes.BallCharge, headPart.CFrame * CFrame.new(0, -0.1, -0.35))

    local weld1 = Instance.new("WeldConstraint")
    weld1.Part0 = headPart
    weld1.Part1 = ballCharge:WaitForChild("Part")
    weld1.Parent = ballCharge:WaitForChild("Part")

    timeManager:GetParticles():AbsoluteEmit(ballCharge)

    task.wait(0.5)

    local projectileCF = headPart.CFrame * CFrame.new(0, -0.1, -0.35)
    local launchImpactCF = CFrame.new(projectileCF.Position) * (headPart.CFrame - headPart.Position)
    local launchImpact = VFXCreationForBasicStuff(Meshes.LaunchImpact, launchImpactCF * CFrame.new(0, 0, -1))
    local projectile = VFXCreationForBasicStuff(Meshes.BallTravel, projectileCF)

    timeManager:GetParticles():AbsoluteEmit(launchImpact)
    timeManager:GetParticles():AbsoluteEmit(projectile)
    timeManager:GetParticles():AbsoluteEnable(projectile)

    local startPos = projectileCF.Position
    local endPos = TargetPosition + Vector3.new(0, -0.5, 0)
    local middle = (startPos + endPos) / 2
    local controlPoint = middle + Vector3.new(0, 0.8, 0)

    local projectileSpeed = 120

    local curveLength = BezierLength(startPos, controlPoint, endPos, 25)

    local distanceTravelled = 0

    local connection
    connection = RunService.Heartbeat:Connect(function(dt)
        distanceTravelled += projectileSpeed * dt * timeManager.Speed

        local t = math.clamp(distanceTravelled / curveLength, 0, 1)

        local bezierPos = Bezier(t, startPos, controlPoint, endPos)

        local nextT = math.clamp(t + 0.02, 0, 1)
        local nextPos = Bezier(nextT, startPos, controlPoint, endPos)

        projectile:PivotTo(CFrame.lookAt(bezierPos, nextPos))

        if t >= 1 then
            connection:Disconnect()
            projectile:Destroy()
            timeManager:GetParticles():AbsoluteEmit(explosion)
            timeManager:GetParticles():AbsoluteEmit(explosionEnd)
        end
    end)
    VFXMaid:Add(connection)

    task.wait(0.97)

    local tp1 = VFXCreationForBasicStuff(Meshes.Tp, RT.CFrame)

    timeManager:GetParticles():AbsoluteEmit(tp1)

    local tween = TweenService:Create(RT, TweenInfo.new(0.05, Enum.EasingStyle.Quart), { CFrame = returnPoint })
    tween:Play()
    VFXMaid:Add(tween)

    task.wait(0.07)

    local landing = VFXCreationForBasicStuff(Meshes.Landing, UnitRootPartCFrame)
    local tp2 = VFXCreationForBasicStuff(Meshes.Tp, UnitRootPartCFrame)
    timeManager:GetParticles():AbsoluteEmit(tp2)
    timeManager:GetParticles():AbsoluteEmit(landing)
end

return Skill

-- 1.167 for the launch -- 2.083, 2.153
