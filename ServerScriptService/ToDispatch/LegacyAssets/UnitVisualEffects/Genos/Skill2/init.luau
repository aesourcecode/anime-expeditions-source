local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Modules = script:WaitForChild("Modules")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))
local task = task
local TweenInfo = TweenInfo

local RNG = Random.new()
local BEZIER_TRAIL_COLOR = Color3.fromRGB(239, 87, 16)

local function jitterColor(color: Color3): Color3
    local function vary(value: number): number
        return math.clamp(value + RNG:NextNumber(-0.1, 0.1), 0, 1)
    end
    return Color3.new(vary(color.R), vary(color.G), vary(color.B))
end

-- Skill
local Skill = {}

Skill.Information = {
    DelayBeforeAttack = 0.2 + 0.3 + 0.5 + 0.25,
    DelayAfterAttack = 1,

    DelayBetweenTicks = 0,
    Ticks = 1
}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = params.TimeManager.task
    local TweenInfo = params.TimeManager.TweenInfo
    local TweenService = timeManager.TweenService

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    local function bezierTrail(origin: Vector3)
        local trailPart = Modules.emit.Mid:Clone()
        trailPart.Parent = EffectsFolder
        timeManager:Debris(trailPart, 3)

        for _, trail in trailPart:GetDescendants() do
            if trail:IsA("Trail") then
                trail.LightEmission = math.clamp(0.7 * RNG:NextNumber(0.85, 1.1), 0, 1)
                trail.Brightness = math.clamp(8 * RNG:NextNumber(0.85, 1.1), 0, 100)
                trail.Lifetime = 0.16
                trail.Color = ColorSequence.new(jitterColor(BEZIER_TRAIL_COLOR), jitterColor(BEZIER_TRAIL_COLOR))

                local widthKeypoints = {}
                for i, keypoint in trail.WidthScale.Keypoints do
                    widthKeypoints[i] =
                        NumberSequenceKeypoint.new(keypoint.Time, keypoint.Value * 2.3, keypoint.Envelope * 2.3)
                end
                trail.WidthScale = NumberSequence.new(widthKeypoints)
            end
        end

        local control = origin + Vector3.new(RNG:NextNumber(-4, 4), RNG:NextNumber(-4, 4), RNG:NextNumber(-4, 4))
        local start = origin + Vector3.new(RNG:NextNumber(-8, 8), RNG:NextNumber(-8, 8), RNG:NextNumber(-8, 8))
        local duration = 10 / 60

        task.spawn(function()
            local startTime = timeManager.Time
            local alpha = 0
            while alpha < 1 and trailPart.Parent do
                alpha = math.min((timeManager.Time - startTime) / duration, 1)
                local position = SkillVFXUtils:QuadraticBezier(alpha, start, control, origin)
                trailPart.CFrame = CFrame.new(position)
                task.wait()
            end
        end)
    end

    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:AddVFX(sound)

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Attack2, Enum.AnimationPriority.Action2, false)
    VFXMaid:AddVFX(animationTrack)

    task.wait(0.2)
    local Projectile = Meshes.Attack2.IncinirateOrb:Clone()
    Projectile.Parent = EffectsFolder
    Projectile.CFrame = UnitRootPartCFrame
        + (UnitRootPartCFrame.LookVector * 1.6)
        + (UnitRootPartCFrame.RightVector * -0.5)
        + Vector3.new(0, 0.25, 0)
    timeManager:Toggle(Projectile.OrbItself, true, nil, true)
    VFXMaid:AddVFX(Projectile)

    task.wait(0.3)
    local thread = task.spawn(function()
        for i = 0, 15, 1 do
            task.wait(0.045)
            bezierTrail(Projectile.Position)
        end
    end)
    VFXMaid:AddVFX(thread)

    local Charge = Meshes.Attack2.SmokeCharge:Clone()
    Charge.Parent = EffectsFolder
    Charge.Position = UnitRootPartCFrame.Position + Vector3.new(0, -1.35, 0)
    VFXMaid:AddVFX(Charge)
    timeManager:Toggle(Charge, true, nil, true)

    task.wait(0.5)
    timeManager:Emit(Projectile.send)
    timeManager:Toggle(Projectile.OrbItself, true, nil, true)
    timeManager:Toggle(Charge, false, nil, true)

    local UpTrail = Meshes.Attack2.UpTrial:Clone()
    UpTrail.Parent = EffectsFolder
    UpTrail.CFrame = Projectile.CFrame
    CFrame.lookAt(UpTrail.Position, TargetRootPartCFrame.Position)
    timeManager:Toggle(UpTrail, true, nil, true)
    VFXMaid:AddVFX(UpTrail)

    local TweenComplete = TweenService:Create(
        UpTrail,
        TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.Out),
        { Position = TargetRootPartCFrame.Position, Orientation = UpTrail.Orientation + Vector3.new(0, 555, 0) }
    )
    TweenComplete:Play()
    VFXMaid:AddVFX(TweenComplete)

    local TweenComplete =
        TweenService:Create(Projectile, TweenInfo.new(0.25, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), {
            Position = TargetRootPartCFrame.Position
        })
    TweenComplete:Play()
    VFXMaid:AddVFX(TweenComplete)

    task.wait(0.25)
    local Impact = Meshes.Attack2.IncinerateImpact:Clone()
    Impact.Parent = EffectsFolder
    Impact.Position = TargetRootPartCFrame.Position + Vector3.new(0, -1, 0)
    timeManager:Emit(Impact)
    timeManager:Toggle(Projectile, false, nil, true)
    VFXMaid:AddVFX(Impact)
end

return Skill
