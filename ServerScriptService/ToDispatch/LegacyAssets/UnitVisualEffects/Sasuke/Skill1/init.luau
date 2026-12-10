local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")

-- Directory
local Modules = script:WaitForChild("Modules")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

local BEZIER_TRAIL_COLOR = Color3.fromRGB(239, 87, 16)

local function jitterColor(color: Color3): Color3
    local function vary(value: number): number
        return math.clamp(value + math.random(-10, 10) / 100, 0, 1)
    end
    return Color3.new(vary(color.R), vary(color.G), vary(color.B))
end

-- Skill
local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = params.TimeManager.task
    local TweenInfo = params.TimeManager.TweenInfo
    local TweenService = timeManager.TweenService

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame
    local startpos = UnitRootPart.CFrame

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    local function bezierTrail(origin: Vector3)
        local trailPart = Modules.emit.Long:Clone()
        trailPart.Parent = EffectsFolder
        timeManager:Debris(trailPart, 3)

        for _, trail in trailPart:GetDescendants() do
            if trail:IsA("Trail") then
                trail.LightEmission = 1
                trail.Brightness = math.random(0.85, 1.1) * 7
                trail.Lifetime = 0.16
                trail.Color = ColorSequence.new(jitterColor(BEZIER_TRAIL_COLOR))

                local widthKeypoints = {}
                for i, keypoint in trail.WidthScale.Keypoints do
                    widthKeypoints[i] =
                        NumberSequenceKeypoint.new(keypoint.Time, keypoint.Value * 2.3, keypoint.Envelope * 2.3)
                end
                trail.WidthScale = NumberSequence.new(widthKeypoints)
            end
        end

        local control = origin + Vector3.new(math.random(-5, 5), math.random(-5, 5), math.random(-5, 5))
        local start = origin + Vector3.new(math.random(-10, 10), math.random(-10, 10), math.random(-10, 10))
        local duration = 10 / 30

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
    local sound = timeManager:PlaySound(UnitRootPart, Sounds.atk1)
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:AddVFX(sound)
    VFXMaid:AddVFX(animationTrack)

    task.wait(0.4)
    local jumpgfx = Meshes.Jump:Clone()
    jumpgfx.Parent = EffectsFolder
    jumpgfx.Position = UnitRootPart.Position
    timeManager:Emit(jumpgfx)
    VFXMaid:AddVFX(jumpgfx)

    local UpTrail = Meshes.UpTrial:Clone()
    UpTrail.Parent = EffectsFolder
    UpTrail.Position = UnitRootPart.Position
    timeManager:Toggle(UpTrail, true, nil, true)
    VFXMaid:AddVFX(UpTrail)

    local TweenComplete =
        TweenService:Create(UpTrail, TweenInfo.new(0.9, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
            Position = UnitRootPart.Position + Vector3.new(0, 6, 0),
            Orientation = UpTrail.Orientation + Vector3.new(0, 155, 0)
        })
    TweenComplete:Play()
    VFXMaid:AddVFX(TweenComplete)

    task.wait(0.2)
    local saas = Meshes.st:Clone()
    saas.Parent = EffectsFolder
    saas.Position = unit.Torso.Position + (UnitRootPart.CFrame.LookVector * 0.7) + Vector3.new(0, 0.5, 0)
    VFXMaid:AddVFX(saas)

    local thread = task.spawn(function()
        for i = 0, 9, 1 do
            task.wait(0.045)
            bezierTrail(saas.Position)
        end
    end)
    VFXMaid:AddVFX(thread)

    task.wait(0.45)
    local Fball = Meshes.FirebAl:Clone()
    Fball.Parent = EffectsFolder
    Fball.Position = unit.Torso.Position + (UnitRootPart.CFrame.LookVector * 1)
    timeManager:Emit(Fball)
    VFXMaid:AddVFX(Fball)

    task.wait(0.3)
    local shttt = Meshes.Send:Clone()
    shttt.Parent = EffectsFolder
    shttt.CFrame = unit.Torso.CFrame + (UnitRootPart.CFrame.LookVector * 1)
    VFXMaid:AddVFX(shttt)
    timeManager:Emit(shttt)
    timeManager:Toggle(saas, false, nil, true)

    local UpTrail = Meshes.UpTrial:Clone()
    UpTrail.Parent = EffectsFolder
    UpTrail.CFrame = unit.Torso.CFrame + (UnitRootPart.CFrame.LookVector * 1)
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
        TweenService:Create(Fball, TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), {
            Position = TargetRootPartCFrame.Position + Vector3.new(0, -1, 0)
        })
    TweenComplete:Play()
    VFXMaid:AddVFX(TweenComplete)

    task.wait(0.3)
    local Impact = Meshes.FireballImpact:Clone()
    Impact.Parent = EffectsFolder
    Impact.CFrame = UnitRootPart.CFrame
    Impact.Position = TargetRootPartCFrame.Position
    timeManager:Emit(Impact)
    VFXMaid:AddVFX(Impact)
    timeManager:Toggle(Fball, false, nil, true)
end

return Skill
