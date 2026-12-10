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

    local UnitRootPart = unit.PrimaryPart
    local rt = unit.PrimaryPart
    local startpos = rt.CFrame

    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    local UnitStats = params.UnitStats or {}
    local Range = UnitStats.Range or 20

    -- Start
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill3, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    task.wait(0.95)
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:AddVFX(sound)

    local Gather = Meshes["MainGather"]:Clone()
    if unit:FindFirstChild("Left Arm") then
        Gather.Parent = unit:FindFirstChild("Left Arm")
    end
    VFXMaid:AddVFX(Gather)
    timeManager:Emit(Gather)

    task.wait(1.6)
    local Readyup = Meshes["Chargeupi"]:Clone()
    Readyup:PivotTo(UnitRootPart.CFrame)
    Readyup.Parent = EffectsFolder
    VFXMaid:AddVFX(Readyup)
    timeManager:Emit(Readyup)
    timeManager:GetMeshEmitter():AbsoluteEmit(Readyup)

    local distance = (UnitRootPartCFrame.Position - TargetRootPartCFrame.Position).Magnitude
    local endpos = UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * distance) -- however long the move is
    task.wait(0.6)

    local dash = Meshes["Chargeupi"]:Clone()
    dash:PivotTo(rt.CFrame + (rt.CFrame.LookVector * -3) + (rt.CFrame.RightVector * 0.5) + Vector3.new(0, 0.5, 0))
    dash.Parent = EffectsFolder
    VFXMaid:AddVFX(dash)

    local DashFX = Meshes["Front"]:Clone()
    DashFX.CFrame = rt.CFrame + (rt.CFrame.LookVector * 0.1) + (rt.CFrame.RightVector * 0.5)
    DashFX.Parent = EffectsFolder
    VFXMaid:AddVFX(DashFX)
    timeManager:Emit(dash)
    timeManager:AdjustSpeed(animationTrack, 1.65)

    local TweenComplete =
        TweenService:Create(rt, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = endpos })
    TweenComplete:Play()

    local TweenComplete =
        TweenService:Create(DashFX, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
            CFrame = endpos
        })
    TweenComplete:Play()
    timeManager:ToggleParticles(DashFX, false)

    task.wait(0.1)
    local thread = task.spawn(function()
        for i = 0, 7, 1 do
            local thread = task.spawn(function() -- for the trail
                local UpTrail = Meshes["UpTrial"]:Clone()
                UpTrail.CFrame = rt.CFrame + (rt.CFrame.LookVector * 8)
                UpTrail.Parent = EffectsFolder
                VFXMaid:AddVFX(UpTrail)

                local TweenComplete =
                    TweenService:Create(UpTrail, TweenInfo.new(0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
                        Position = UpTrail.Position + Vector3.new(0, 2, 0) + (rt.CFrame.LookVector * -6),
                        Orientation = UpTrail.Orientation + Vector3.new(0, 0, math.random(100, 255))
                    })
                TweenComplete:Play()
            end)
            VFXMaid:AddVFX(thread)
            task.wait(0.1)
        end
    end)
    VFXMaid:AddVFX(thread)

    task.wait(0.05)
    timeManager:Emit(dash)

    task.wait(0.1)
    timeManager:ToggleParticles(DashFX, true)

    task.wait(0.15)
    timeManager:ToggleParticles(DashFX, false)

    local Impact = Meshes["TheImpact"]:Clone()
    Impact:PivotTo(rt.CFrame + (rt.CFrame.LookVector * 9) + (rt.CFrame.RightVector * 0.5) + Vector3.new(0, 2, 0))
    Impact.Parent = EffectsFolder
    VFXMaid:AddDelayed(Impact, 5)
    timeManager:Emit(Impact)
    timeManager:GetMeshEmitter():AbsoluteEmit(Impact)

    task.wait(0.07)
    timeManager:ToggleParticles(DashFX, false)
    timeManager:AdjustSpeed(animationTrack, 1.22)

    local Pierece = Meshes["Pierce"]:Clone()
    Pierece:PivotTo(rt.CFrame + (rt.CFrame.LookVector * 5))
    Pierece.Parent = EffectsFolder
    VFXMaid:AddDelayed(Pierece, 5)
    timeManager:Emit(Pierece)
    timeManager:GetMeshEmitter():AbsoluteEmit(Pierece)

    task.wait(1.65)
    -- timeManager:Emit(unit.FX.Blink)
    rt.CFrame = startpos
end

return Skill
