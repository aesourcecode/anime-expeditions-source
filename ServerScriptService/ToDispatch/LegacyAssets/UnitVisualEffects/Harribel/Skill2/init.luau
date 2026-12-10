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
    local TweenService = timeManager.TweenService
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame
    local TargetPosition = TargetRootPartCFrame.Position
    local VFXMaid = params.VFXMaid

    local RT: BasePart = unit.HumanoidRootPart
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

    local function align(obj1, obj2)
        VFXMaid:Add(RunService.RenderStepped:Connect(function()
            if not obj1.Parent or not obj2.Parent then
                return
            end
            local pivot = CFrame.new(obj2:GetPivot().Position) * CFrame.Angles(RT.CFrame:ToEulerAnglesXYZ())
            obj1:PivotTo(pivot)
        end))
    end

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(RT, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    task.wait(0.3)
    local Gather = VFXCreationForBasicStuff(Meshes.Gather, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Gather)

    task.wait(0.9)
    local Slash = VFXCreationForBasicStuff(Meshes.Slash, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Slash)

    task.wait(0.9)
    local distance = Utils:GetMagnitude(UnitRootPartCFrame, TargetRootPartCFrame, true)
    local offset = UnitRootPartCFrame.LookVector * (distance * 0.8)

    local tweenInfo = TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
    local tween = TweenService:Create(RT, tweenInfo, { CFrame = UnitRootPartCFrame + offset })
    VFXMaid:Add(tween)
    tween:Play()

    local RG = VFXCreationForBasicStuff(Meshes.RG, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(RG)
    align(RG, unit.Torso)

    task.wait(0.9)
    local Ready = VFXCreationForBasicStuff(Meshes.Ready, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Ready)
    align(Ready, unit.Torso)

    task.wait(0.1)
    local Projectile = VFXCreationForBasicStuff(Meshes.Projectile, RT.CFrame + (RT.CFrame.LookVector * 2))
    timeManager:GetParticles():AbsoluteEmit(Projectile)

    local projectileTween = TweenService:Create(
        Projectile,
        TweenInfo.new(0.27, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0),
        { CFrame = TargetRootPartCFrame }
    )
    VFXMaid:Add(projectileTween)
    projectileTween:Play()

    task.wait(0.27)
    local Impact = VFXCreationForBasicStuff(Meshes.Impact, Projectile.CFrame)
    timeManager:GetParticles():AbsoluteEmit(Impact)

    task.wait(0.5)
    RT.CFrame = UnitRootPartCFrame
end

return Skill
