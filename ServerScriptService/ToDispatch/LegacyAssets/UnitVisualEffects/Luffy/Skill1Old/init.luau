local DebrisService = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")

-- Directory
local Modules = script:WaitForChild("Modules")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local emit = require(Modules.emit)
local Types = require(Shared:WaitForChild("Types"))

-- Skill
local Skill = {}

Skill.Information = {
    DelayBetweenTicks = 0,
    Ticks = 1,

    DelayBeforeAttack = 0.9 + 0.3,
    DelayAfterAttack = 1,
    CastHitboxAfterAttack = false
}

local function Bezier(t, p0, p1, p2)
    return (1 - t) ^ 2 * p0 + 2 * (1 - t) * t * p1 + t ^ 2 * p2
end

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = params.TimeManager.task
    local TweenInfo = params.TimeManager.TweenInfo

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector
    local _sound = timeManager:PlaySound(UnitRootPart, Sounds.atk1)
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Attack1, Enum.AnimationPriority.Action3, false)

    local SavedDirection = UnitRootPart.CFrame.LookVector
    local startpos = UnitRootPart.CFrame

    task.wait(0.9)
    local Sjumpdash = Meshes.Jumpandash2in1combinationwow:Clone()
    Sjumpdash.Parent = EffectsFolder
    Sjumpdash.CFrame = UnitRootPartCFrame
    emit.emitvfx(Sjumpdash)
    VFXMaid:AddVFX(Sjumpdash)

    local thread = task.spawn(function()
        local Magnitude = (UnitRootPartCFrame.Position - TargetRootPartCFrame.Position).Magnitude
        local Direction = (TargetRootPartCFrame.Position - UnitRootPartCFrame.Position).Unit * Vector3.new(1, 0, 1)

        local PointA = UnitRootPartCFrame
        local PointB = UnitRootPartCFrame + (Direction * Magnitude * 0.5) + Vector3.new(0, 5, 0)
        local PointC = UnitRootPartCFrame + (Direction * Magnitude)

        local duration = 0.3
        local start = tick()

        while true do
            local alpha = (tick() - start) / duration
            if alpha >= 1 then
                break
            end

            UnitRootPart.CFrame = CFrame.new(Bezier(alpha, PointA.Position, PointB.Position, PointC.Position))
                * CFrame.Angles(UnitRootPartCFrame:ToEulerAnglesXYZ())

            if alpha > 0.7 and alpha < 0.74 then
                local Punch = Meshes.LuffYpunch:Clone()
                Punch.Parent = EffectsFolder
                Punch.CFrame = CFrame.lookAt(UnitRootPart.CFrame.Position, TargetRootPartCFrame.Position)
                emit.emitvfx(Punch)
                VFXMaid:AddVFX(Punch)
            end
            task.wait()
        end

        UnitRootPart.CFrame = CFrame.new(Bezier(1, PointA.Position, PointB.Position, PointC.Position))
            * CFrame.Angles(UnitRootPartCFrame:ToEulerAnglesXYZ())

        local Impact = Meshes.FinalImpactluffy:Clone()
        Impact.Parent = EffectsFolder
        Impact.CFrame = CFrame.new(TargetRootPartCFrame.Position)
        emit.emitvfx(Impact)
        VFXMaid:AddVFX(Impact)

        task.wait(0.2)
        local TpEffect = Meshes.YutaTP:Clone()
        TpEffect.Parent = EffectsFolder
        TpEffect.CFrame = TargetRootPartCFrame
        VFXMaid:AddVFX(TpEffect)
        emit.emitvfx(TpEffect)
    end)
    VFXMaid:AddVFX(thread)

    task.wait(0.45)
    local TpEffect = Meshes.YutaTP:Clone()
    TpEffect.Parent = EffectsFolder
    TpEffect.CFrame = UnitRootPartCFrame
    DebrisService:AddItem(TpEffect, 2)
    emit.emitvfx(TpEffect)

    animationTrack:Stop(0.2)
    UnitRootPart.CFrame = UnitRootPartCFrame
end

return Skill
