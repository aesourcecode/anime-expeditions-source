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

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    local Fish = VFXCreationForBasicStuff(Meshes.Fish, RT:GetPivot())
    local animationTracFFFk =
        timeManager:PlayAnimation(Fish.Fish, Animations.Skill1Fish, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack, animationTracFFFk)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(RT, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    local from = startpos.Position
    local to = TargetPosition - (TargetPosition - from).Unit * 4
    local mid = (from + to) * 0.5 + Vector3.yAxis * 5

    Bezier(RT, 0.45, startpos.Position, mid, to)

    task.wait(0.25)
    Fish:PivotTo(RT:GetPivot())
    local Slash = VFXCreationForBasicStuff(Meshes.Slash, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Slash)

    task.wait(0.7)
    Fish.Fish.PrimaryPart.Transparency = 0
    local Skip3 = VFXCreationForBasicStuff(Meshes.Skip3, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Skip3)
    local Slash2 = VFXCreationForBasicStuff(Meshes.Slash2, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Slash2)

    task.wait(0.5)
    local SkipG = VFXCreationForBasicStuff(Meshes.SkipG, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(SkipG)

    task.wait(1)
    local FishSpawn = VFXCreationForBasicStuff(Meshes.FishSpawn, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(FishSpawn)

    task.wait(0.4)
    local FishUp = VFXCreationForBasicStuff(Meshes.FishUp, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(FishUp)

    local thread = task.spawn(function()
        local returnMid = (from + to) * 0.5 + Vector3.yAxis * 5
        Bezier(RT, 1.15, RT.Position, returnMid, startpos.Position)
    end)
    VFXMaid:Add(thread)

    local FishImpact = VFXCreationForBasicStuff(Meshes.FishImpact, RT:GetPivot())
    task.wait(0.3)
    timeManager:GetParticles():AbsoluteEmit(FishImpact)

    task.wait(0.5)
    Fish:Destroy()
    RT.CFrame = startpos
end

return Skill
