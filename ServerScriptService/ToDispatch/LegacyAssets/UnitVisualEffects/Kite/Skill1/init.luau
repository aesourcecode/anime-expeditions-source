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

    local function TweenModelForward(model, directionPart, distance, tweenInfo)
        local direction = directionPart.CFrame.LookVector * Vector3.new(1, 0, 1)
        if direction.Magnitude > 0 then
            direction = direction.Unit
        end
        for _, part in model:GetDescendants() do
            if part:IsA("BasePart") then
                local partTween = TweenService:Create(part, tweenInfo, {
                    CFrame = part.CFrame + direction * distance
                })
                VFXMaid:Add(partTween)
                partTween:Play()
            end
        end
    end

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(RT, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    task.wait(0.5)
    local SytcheSpinEnalb = VFXCreationForBasicStuff(Meshes.SytcheSpinEnalb, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(SytcheSpinEnalb)

    task.wait(1.25)
    local Endn = VFXCreationForBasicStuff(Meshes.End, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Endn)

    task.wait(0.5)
    local ReadySparkle = VFXCreationForBasicStuff(Meshes.ReadySparkle, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(ReadySparkle)

    task.wait(0.3)
    local Slash = VFXCreationForBasicStuff(Meshes.Slash, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Slash)

    local ProjectileSlash = VFXCreationForBasicStuff(Meshes.SlashProjectile, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(ProjectileSlash)

    local _slashendpos = CFrame.lookAt(TargetRootPartCFrame.Position, TargetRootPartCFrame.Position + SavedDirection)
    TweenModelForward(
        ProjectileSlash,
        ProjectileSlash.PrimaryPart,
        20,
        TweenInfo.new(0.2, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)
    )
    task.wait(0.5)
end

return Skill
