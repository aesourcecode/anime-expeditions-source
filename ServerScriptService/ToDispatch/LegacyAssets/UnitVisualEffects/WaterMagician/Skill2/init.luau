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

    local look, right = startpos.LookVector, startpos.RightVector

    local function SpawnOrb(offset, scale)
        local Orb = VFXCreationForBasicStuff(Meshes.Orb, CFrame.new(startpos.Position + offset))
        Orb:ScaleTo(scale)
        timeManager:GetParticles():AbsoluteEmit(Orb)
        return Orb
    end

    local function Lanychorb(Orb, duration, arc, spread)
        VFXMaid:Add(task.spawn(function()
            local hit = Orb:FindFirstChild("Orb Punch")
            timeManager:GetParticles():AbsoluteEmit(hit)

            local from = Orb:GetPivot().Position
            local to = TargetPosition
                + Vector3.new(math.random(-spread, spread), 0, math.random(-spread, spread))
                + Vector3.new(0, -1, 0)
            local mid = (from + to) * 0.5 + Vector3.yAxis * arc

            local elapsed = 0
            while elapsed < duration do
                local a = math.clamp(elapsed / duration, 0, 1) ^ 2
                Orb:PivotTo(CFrame.new(from:Lerp(mid, a):Lerp(mid:Lerp(to, a), a)))
                elapsed += RunService.Heartbeat:Wait() * timeManager.Speed
            end
            Orb:PivotTo(CFrame.new(to))

            local Impact = VFXCreationForBasicStuff(Meshes.Move1, CFrame.new(to))
            timeManager:GetParticles():AbsoluteEmit(Impact)
            Orb:Destroy()
        end))
    end

    local function TP(orb, distance)
        local orbPos = orb:GetPivot().Position
        local dir = (TargetPosition - orbPos) * Vector3.new(1, 0, 1)
        dir = if dir.Magnitude > 0.01 then dir.Unit else look

        RT.Anchored = true
        RT.CFrame = CFrame.lookAlong(orbPos - dir * distance, dir)
        timeManager:GetParticles():AbsoluteEmit(VFXCreationForBasicStuff(Meshes.TZP, RT.CFrame))
    end

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill2, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(RT, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    local wasAnchored = RT.Anchored
    VFXMaid:GiveTasks(function()
        RT.Anchored = wasAnchored
    end)

    task.wait(0.9)
    local punchOrb = SpawnOrb(look * 4 + right * 3.5, 1.00)
    local kickOrb = SpawnOrb(look * 5 - right * 3.0, 0.70)
    local pushOrb = SpawnOrb(look * 3 + right * 0.5, 1.35)

    task.wait(0.5)
    TP(punchOrb, 4)
    task.wait(0.5)
    Lanychorb(punchOrb, 0.35, 3, 3)

    task.wait(0.8)
    TP(kickOrb, 4)
    task.wait(0.5)
    Lanychorb(kickOrb, 0.55, 12, 4)

    task.wait(0.6)
    TP(pushOrb, 3.5)
    task.wait(0.5)
    Lanychorb(pushOrb, 0.55, 5, 6)

    task.wait(0.9)
    RT.Anchored = wasAnchored
end

return Skill
