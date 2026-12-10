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
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill3, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(RT, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    local function PopIn(model: Model, duration: number?, from: number?, to: number?)
        duration = duration or 0.3
        from, to = from or 0.01, to or 1

        model:ScaleTo(from)

        local scale = Instance.new("NumberValue")
        scale.Value = from
        local conn = scale.Changed:Connect(function(v)
            model:ScaleTo(v)
        end)

        local tween =
            TweenService:Create(scale, TweenInfo.new(duration, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                Value = to
            })

        VFXMaid:Add(scale)
        VFXMaid:GiveTasks(conn)
        VFXMaid:GiveTasks(tween)

        tween:Play()
        return tween
    end
    local function MoveTo(model: PVInstance, goalCF: CFrame, duration: number?, style, direction)
        local cf = Instance.new("CFrameValue")
        cf.Value = model:GetPivot()
        local conn = cf.Changed:Connect(function(v)
            model:PivotTo(v)
        end)

        local tween = TweenService:Create(
            cf,
            TweenInfo.new(duration or 1, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out),
            { Value = goalCF }
        )

        VFXMaid:Add(cf)
        VFXMaid:GiveTasks(conn)
        VFXMaid:GiveTasks(tween)

        tween:Play()
        return tween
    end
    task.wait(0.25)
    local Jump = VFXCreationForBasicStuff(Meshes.Jump, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Jump)
    task.wait(0.9)
    local PoleSlam = VFXCreationForBasicStuff(Meshes.PoleSlam, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(PoleSlam)
    task.wait(0.2)
    local Raigoo = VFXCreationForBasicStuff(Meshes.Raigo, UnitRootPartCFrame + Vector3.new(0, 15, 0))

    PopIn(Raigoo, 1)
    task.wait(0.8)
    local Tp1 = VFXCreationForBasicStuff(Meshes.Tp1, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Tp1)
    task.wait(0.2)
    MoveTo(Raigoo, UnitRootPartCFrame + Vector3.new(0, 10, 0), 1.3, Enum.EasingStyle.Linear, Enum.EasingDirection.In)
    task.wait(0.45)
    local Tp2 = VFXCreationForBasicStuff(Meshes.Tp2, unit.Torso:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Tp2)
    task.wait(0.75)
    local Lightningdown = VFXCreationForBasicStuff(Meshes.g2, RT:GetPivot() + Vector3.new(0, 10, 0))
    timeManager:GetParticles():AbsoluteEmit(Lightningdown)
    task.wait(0.1)

    MoveTo(Raigoo, UnitRootPartCFrame + Vector3.new(0, 1.5, 0), 0.2, Enum.EasingStyle.Linear, Enum.EasingDirection.In)

    task.wait(0.1)
    local impact = VFXCreationForBasicStuff(Meshes.Impact, RT:GetPivot() + Vector3.new(0, 0.5, 0))
    timeManager:GetParticles():AbsoluteEmit(impact)
    timeManager:GetParticles():Disable(Raigoo)
end

return Skill
