local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Utils = require(Shared:WaitForChild("Utils"))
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
    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local playingSound = timeManager:PlaySound(RT, sound, true)
        VFXMaid:Add(playingSound)
    end

    local SavedDirection = RT.CFrame.LookVector
    local startpos = unit:GetPivot()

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

    local from = startpos.Position
    local to = TargetPosition - (TargetPosition - from).Unit * 4
    local mid = (from + to) * 0.5 + Vector3.yAxis * 2
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    task.wait(0.33)

    local Charge = VFXCreationForBasicStuff(Meshes.Charge, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Charge)

    task.wait(1.9)
    local UP = VFXCreationForBasicStuff(Meshes.UP, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(UP)

    task.wait(0.04)
    local distance = Utils:GetMagnitude(UnitRootPartCFrame, TargetRootPartCFrame, true)
    local offset = UnitRootPartCFrame.LookVector * (distance * 0.8)
    RT.CFrame = UnitRootPartCFrame + offset

    task.wait(0.01)
    local AIR = VFXCreationForBasicStuff(Meshes.AIR, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(AIR)

    task.wait(0.25)
    local Slash = VFXCreationForBasicStuff(Meshes.Slash, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Slash)

    task.wait(1)
    local TPFX2 = VFXCreationForBasicStuff(Meshes.TPFX2, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(TPFX2)
    task.wait(0.04)
    unit:PivotTo(startpos)
    task.wait(0.01)
    local TPFX = VFXCreationForBasicStuff(Meshes.TPFX, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(TPFX)
end

return Skill
