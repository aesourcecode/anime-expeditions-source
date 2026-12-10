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
    local TweenService = timeManager.TweenService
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
    local to = TargetPosition - (TargetPosition - from).Unit * 2 + Vector3.new(0, 10, 0)
    local mid = (from + to) * 0.5 + Vector3.yAxis * 5

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local Jump = VFXCreationForBasicStuff(Meshes.Jump, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Jump)

    local thread = task.spawn(function()
        Bezier(unit, 0.85, startpos.Position, mid, to)
    end)
    VFXMaid:Add(thread)

    task.wait(1.4)

    local MainFX = VFXCreationForBasicStuff(Meshes.MainFX, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(MainFX)
    task.wait(0.8)
    local driver = Instance.new("CFrameValue")
    driver.Value = unit:GetPivot()
    VFXMaid:Add(driver)
    VFXMaid:Add(driver.Changed:Connect(function(cf)
        unit:PivotTo(cf)
    end))
    local tween =
        TweenService:Create(driver, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.In, 0, false, 0), {
            Value = driver.Value + Vector3.new(0, -10, 0)
        })
    VFXMaid:Add(tween)
    tween:Play()

    task.wait(0.5)
    local TP = VFXCreationForBasicStuff(Meshes.TP, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(TP)
    task.wait(0.05)
    unit:PivotTo(startpos)
    TP.CFrame = RT:GetPivot()
    timeManager:GetParticles():AbsoluteEmit(TP)
end

return Skill
