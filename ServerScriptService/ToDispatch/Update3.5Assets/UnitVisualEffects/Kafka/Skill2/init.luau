local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local UnitUtils = require(Shared:WaitForChild("UnitUtils"))
local Types = require(Shared:WaitForChild("Types"))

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
    local AttackPosition = TargetPosition + Vector3.new(0, UnitUtils:GetUnitBoundingBoxSize(unit.Name, unit).Y / 2, 0)
    local VFXMaid = params.VFXMaid

    local RT = unit.HumanoidRootPart
    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local playingSound = timeManager:PlaySound(RT, sound, true)
        VFXMaid:Add(playingSound)
    end
    local targetOffset = AttackPosition - RT.Position
    local flatOffset = Vector3.new(targetOffset.X, 0, targetOffset.Z)
    local SavedDirection = if flatOffset.Magnitude > 0.001 then flatOffset.Unit else RT.CFrame.LookVector

    local startpos = RT.CFrame
    local extraoffset = 0.35

    local function VFXCreationForBasicStuff(TheFX, CFrameset, Parent)
        local Part = TheFX:Clone()
        Part:PivotTo(CFrameset + Vector3.new(0, extraoffset, 0))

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

    local SteppingVFX = VFXCreationForBasicStuff(Meshes.SteppingVFX, RT:GetPivot())

    local function runfx()
        SteppingVFX:PivotTo(RT.CFrame)
        timeManager:GetParticles():AbsoluteEmit(SteppingVFX)
    end

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    TweenService:Create(RT, TweenInfo.new(1.1, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), {
        CFrame = CFrame.lookAt(AttackPosition, AttackPosition + SavedDirection) + (SavedDirection * -4)
    }):Play()

    task.wait(0.2)
    local RunStart = VFXCreationForBasicStuff(Meshes.RunStart, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(RunStart)
    task.wait(0.1)
    runfx()
    task.wait(0.25)
    runfx()
    task.wait(0.15)
    runfx()
    task.wait(0.15)
    runfx()

    task.wait(0.17)

    local Jump = VFXCreationForBasicStuff(Meshes.Jump, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Jump)

    task.wait(0.4)
    local Top = VFXCreationForBasicStuff(Meshes.Top, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Top)
    task.wait(0.25)
    local Impact = VFXCreationForBasicStuff(Meshes.Impact, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Impact)

    task.wait(1)

    local from = startpos.Position
    local to = TargetPosition - (TargetPosition - from).Unit * 4
    local mid = (from + to) * 0.5 + Vector3.yAxis * 5

    Bezier(RT, 0.45, RT.Position, mid, startpos.Position)
end

return Skill
