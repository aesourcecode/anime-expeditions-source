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

    local startpos = RT.CFrame

    local function VFXCreationForBasicStuff(TheFX, CFrameset, Parent)
        local Part = TheFX:Clone()
        Part:PivotTo(CFrameset)

        if Parent then
            Part.Parent = Parent
        else
            Part.Parent = EffectsFolder
        end
        for _, v in Part:GetDescendants() do
            if v:IsA("BasePart") then
                v.Anchored = true
            end
        end
        timeManager:TrackParticles(Part)
        VFXMaid:Add(Part)
        return Part
    end

    local function BezierMove(subjects, duration, ease, aim, rot, ...)
        local points = { ... }
        local finish = points[#points]
        local approach = (finish - points[1]).Unit
        local elapsed = 0

        while elapsed < duration do
            local a = ease(elapsed / duration)
            local p = table.clone(points)
            for k = #p - 1, 1, -1 do
                for i = 1, k do
                    p[i] = p[i]:Lerp(p[i + 1], a)
                end
            end

            local at = p[1]
            local cf = CFrame.lookAt(at, if (aim - at).Magnitude > 0.1 then aim else at + approach) * rot
            for _, s in subjects do
                s:PivotTo(cf)
            end

            elapsed += RunService.Heartbeat:Wait() * timeManager.Speed
        end

        local cf = CFrame.lookAt(finish, finish + approach) * rot
        for _, s in subjects do
            s:PivotTo(cf)
        end
    end

    local function easeOut(a)
        return 1 - (1 - a) ^ 4
    end
    local function easeIn(a)
        return a * a
    end

    local function MaskSpawn()
        local thread = task.spawn(function()
            local UnitRootPartCFrame = RT.CFrame
            local unitPos = UnitRootPartCFrame.Position
            local look, right = UnitRootPartCFrame.LookVector, UnitRootPartCFrame.RightVector

            local spawnPos = unitPos
                + (look * math.random(3, 6))
                + Vector3.new(math.random(-3, 3), math.random(0, 2), math.random(-3, 3))
            local behindPos = unitPos
                + (look * math.random(-9, -6))
                + (right * math.random(-4, 4))
                + Vector3.new(0, math.random(5, 9), 0)
            local impactPos = TargetRootPartCFrame.Position + Vector3.new(math.random(-6, 6), -1, math.random(-6, 6))
            local randRot = CFrame.Angles(
                math.rad(math.random(-6, 6)),
                math.rad(math.random(-25, 25)),
                math.rad(math.random(-6, 6))
            )

            local Mask = VFXCreationForBasicStuff(Meshes.Mask, CFrame.lookAt(spawnPos, impactPos) * randRot)
            timeManager:GetParticles():AbsoluteEmit(Mask)

            local swing = (spawnPos + behindPos) * 0.5
                + (right * math.random(-8, 8))
                + Vector3.new(0, math.random(3, 6), 0)
            BezierMove({ Mask }, 0.35, easeOut, impactPos, randRot, spawnPos, swing, behindPos)

            task.wait(0.15)

            local lead = behindPos:Lerp(impactPos, 0.4)
                + (right * math.random(-4, 4))
                + Vector3.new(0, math.random(0, 5), 0)
            BezierMove({ Mask }, 0.2, easeIn, impactPos, randRot, behindPos, lead, impactPos)

            local Impact = VFXCreationForBasicStuff(Meshes.MaskImpact, CFrame.new(impactPos))
            Impact:PivotTo(CFrame.new(impactPos) * Impact.CFrame.Rotation)
            timeManager:GetParticles():AbsoluteEmit(Impact)
            Mask:Destroy()
        end)
        VFXMaid:Add(thread)
    end

    local function Bezier(subject, duration, ...)
        local points = { ... }
        local root = subject:IsA("Model") and subject.PrimaryPart or subject
        local rotation, wasAnchored = root.CFrame.Rotation, root.Anchored
        root.Anchored = true
        VFXMaid:GiveTasks(function()
            root.Anchored = wasAnchored
        end)

        local elapsed = 0
        while elapsed < duration do
            local a = elapsed / duration
            a = 1 - (1 - a) ^ 3

            local p = table.clone(points)
            for k = #p - 1, 1, -1 do
                for i = 1, k do
                    p[i] = p[i]:Lerp(p[i + 1], a)
                end
            end

            subject:PivotTo(CFrame.new(p[1]) * rotation)
            elapsed += RunService.Heartbeat:Wait() * timeManager.Speed
        end

        subject:PivotTo(CFrame.new(points[#points]) * rotation)
        root.Anchored = wasAnchored
    end

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(RT, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    local from = startpos.Position
    local to = TargetPosition - (TargetPosition - from).Unit * 4
    local mid = (from + to) * 0.5 + Vector3.yAxis * 5

    Bezier(RT, 0.6, from, mid, to)
    task.wait(0.1)
    for i = 1, 3 do
        MaskSpawn()
    end
    local Impact = VFXCreationForBasicStuff(Meshes.Slash, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Impact)

    task.wait(0.2)
    local Skip = VFXCreationForBasicStuff(Meshes.Skip, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Skip)
    task.wait(0.7)

    local Skip2 = VFXCreationForBasicStuff(Meshes.Skip2, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Skip2)

    task.wait(0.5)

    local GunShot = VFXCreationForBasicStuff(Meshes.GunShot, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(GunShot)
    task.wait(0.5)

    local Crash = VFXCreationForBasicStuff(Meshes.Crash, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Crash)

    task.wait(0.1)

    local returnMid = (from + to) * 0.5 + Vector3.yAxis * 5

    Bezier(RT, 1.15, RT.Position, returnMid, startpos.Position)
end

return Skill
