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
    local task = params.TimeManager.task
    local TweenInfo = params.TimeManager.TweenInfo
    local TweenService = timeManager.TweenService

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame
    local SavedDirection = UnitRootPartCFrame.LookVector

    local VFXMaid = params.VFXMaid
    local sound = timeManager:PlaySound(UnitRootPart, Sounds.atk1)
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Attack1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(sound, animationTrack)

    local trailPart = Meshes.Handle:Clone()
    trailPart.Parent = EffectsFolder

    local weld = Instance.new("Weld", trailPart)
    weld.Part0 = unit:FindFirstChild("Right Arm")
    weld.Part1 = trailPart
    weld.C1 *= CFrame.Angles(math.rad(90), 0, 0)
    VFXMaid:AddVFX(trailPart)

    local function attackslashes(attack, multio, mathrad)
        local thread = task.spawn(function()
            local info = TweenInfo.new(0.15, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
            local goalCFrame = UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * (3 * multio))
            local tween = TweenService:Create(UnitRootPart, info, { CFrame = goalCFrame })
            tween:Play()
            VFXMaid:Add(tween)

            task.wait(0.0745)

            local Slash = attack:Clone()
            Slash.Parent = EffectsFolder
            Slash:ScaleTo(1 * multio)
            Slash:PivotTo(goalCFrame)
            timeManager:Emit(Slash)
            VFXMaid:AddVFX(Slash)

            local tween = TweenService:Create(
                Slash.PrimaryPart.BeamSlash,
                TweenInfo.new(0.15, Enum.EasingStyle.Linear, Enum.EasingDirection.Out),
                { WorldCFrame = Slash.PrimaryPart.CFrame * CFrame.Angles(0, math.rad(mathrad), 0) }
            )
            VFXMaid:AddVFX(tween)

            for i, v in pairs(Slash:GetDescendants()) do
                if v:IsA("Beam") then
                    v.Enabled = true

                    local TweenComplete =
                        TweenService:Create(v, TweenInfo.new(0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
                            Width0 = 0
                        }) --tweens for the beams to dissapear smoothly
                    TweenComplete:Play()
                    VFXMaid:AddVFX(TweenComplete)

                    local TweenComplete =
                        TweenService:Create(v, TweenInfo.new(0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
                            Width1 = 0
                        })
                    TweenComplete:Play()
                    VFXMaid:AddVFX(TweenComplete)
                end
            end
        end)
        VFXMaid:AddVFX(thread)
    end

    task.wait(0.3)
    attackslashes(Meshes.Atk1.SlashRight, 1, -100)

    task.wait(0.3)
    attackslashes(Meshes.Atk1.SlashLeft, 1.5, 100)

    task.wait(0.3)
    attackslashes(Meshes.Atk1.SlashRight, 2, -100)

    task.wait(0.3)
    attackslashes(Meshes.Atk1.Lastr, 3, 100)

    task.wait(1.2)
    local Tp = Meshes.YutaTP:Clone()
    Tp.Parent = EffectsFolder
    Tp.Position = UnitRootPartCFrame.Position
    VFXMaid:AddVFX(Tp)
    timeManager:Emit(Tp)

    task.wait(0.05)
    UnitRootPart.CFrame = UnitRootPartCFrame

    task.wait(0.05)
    local Tp = Meshes.YutaTP:Clone()
    Tp.Parent = EffectsFolder
    Tp.CFrame = UnitRootPartCFrame
    timeManager:Emit(Tp)
    VFXMaid:AddVFX(Tp)

    task.wait(1)
end

return Skill
