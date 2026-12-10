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

function Bezier(t, p0, p1, p2)
    return (1 - t) ^ 2 * p0 + 2 * (1 - t) * t * p1 + t ^ 2 * p2
end

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local TweenInfo = timeManager.TweenInfo
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame
    local TargetPosition = TargetRootPartCFrame.Position
    local VFXMaid = params.VFXMaid

    local function VFXCreationForBasicStuff(TheFX, CFrameset, Parent)
        local Part = TheFX:Clone()
        Part:PivotTo(CFrameset)

        if Parent then
            Part.Parent = Parent
        else
            Part.Parent = EffectsFolder
        end
        VFXMaid:AddVFX(Part)
        return Part
    end

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill, Enum.AnimationPriority.Action2, false)
    VFXMaid:GiveTasks(animationTrack)

    local sound = timeManager:PlaySound(unit.PrimaryPart, Sounds:FindFirstChildOfClass("Sound"), true)
    VFXMaid:GiveTasks(sound)
    task.wait(0.65)

    local DomainFX = VFXCreationForBasicStuff(Meshes.DomainFX, UnitRootPartCFrame)
    timeManager:GetMeshEmitterV2():AbsoluteEmit(DomainFX)

    for i = 1, 15 do
        task.wait(0.05)
        local bunnyspawnThread = task.spawn(function()
            local Bunny = VFXCreationForBasicStuff(
                Meshes.Bunny,
                UnitRootPartCFrame + Vector3.new(math.random(-5, 5), -1, math.random(-5, 5))
            )
            local BunnyAnimation =
                timeManager:PlayAnimation(Bunny, Animations.Bunny, Enum.AnimationPriority.Action2, true)
            VFXMaid:GiveTasks(BunnyAnimation)

            if i % 3 == 0 then
                local BunnySpawnFX = VFXCreationForBasicStuff(Meshes.BunnySpawn, Bunny:GetPivot())
                timeManager:GetMeshEmitterV2():AbsoluteEmit(BunnySpawnFX)
            end

            local BunnyPos = Bunny.RootPart.Position
            local enemypos = TargetRootPartCFrame.Position + Vector3.new(math.random(-7, 7), -1.35, math.random(-7, 7))
            local Duration = 0.7

            local PointA = BunnyPos
            local PointB = (BunnyPos + enemypos) / 2 + Vector3.new(0, 10, 0)
            local PointC = enemypos

            local elapsed = 0
            while elapsed < Duration do
                local dt = game:GetService("RunService").Heartbeat:Wait() * timeManager:GetCurrentSpeed()
                elapsed += dt
                local t = math.clamp(elapsed / Duration, 0, 1)

                local currentPos = Bezier(t, PointA, PointB, PointC)

                if (PointC - currentPos).Magnitude > 0.01 then
                    Bunny.RootPart.CFrame = CFrame.lookAt(currentPos, PointC)
                else
                    Bunny.RootPart.CFrame = CFrame.lookAt(currentPos, currentPos + (PointC - PointA).Unit)
                end
            end
            Bunny.RABIT.Transparency = 1

            if i % 3 == 0 then
                local impactCFrame = Bunny:GetPivot() * CFrame.new(0, 0.5, 0)
                local BunnyImpactFX = VFXCreationForBasicStuff(Meshes.BunnyKaboom, impactCFrame)
                timeManager:GetMeshEmitterV2():AbsoluteEmit(BunnyImpactFX)
            end
        end)
        VFXMaid:Add(bunnyspawnThread)
    end
end

return Skill
