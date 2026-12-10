-- Vegeta dirty fireworks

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
local bezier = require(Modules.Bezier)
local projectile = require(Modules.Projectile)
local Formation = require(Modules.Formation)
local Timeline = require(Modules.Timeline)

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
    local rt = unit:WaitForChild("HumanoidRootPart")
    local _lArm = unit:WaitForChild("Left Arm")
    local rng = Random.new()
    local magnitude = (UnitRootPartCFrame.Position - TargetRootPartCFrame.Position).Magnitude * 0.95
    local startingPoint = rt.CFrame
    local flatBack = (UnitRootPartCFrame.Position - TargetPosition) * Vector3.new(1, 0, 1)
    local awayFromTarget = flatBack.Magnitude > 0 and flatBack.Unit or -UnitRootPartCFrame.LookVector
    local pivotPosition = UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * magnitude)
    local rushTween = TweenService:Create(rt, TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
        CFrame = pivotPosition
    })
    local returnTween = TweenService:Create(rt, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
        CFrame = startingPoint
    })
    VFXMaid:Add(rushTween)
    VFXMaid:Add(returnTween)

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

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill3, Enum.AnimationPriority.Action, false)
    VFXMaid:GiveTasks(animationTrack)

    local soundInstance = Sounds:FindFirstChildOfClass("Sound")
    if soundInstance then
        local sound = timeManager:PlaySound(unit.PrimaryPart, soundInstance, true)
        VFXMaid:GiveTasks(sound)
    end

    local FireSmallFireworks

    local function FireBezierProjectile(data)
        local projectilePart = data.Projectile

        if not projectilePart then
            projectilePart = VFXCreationForBasicStuff(data.Mesh, CFrame.new(data.Start), data.Parent)

            timeManager:GetParticles():AbsoluteEmit(projectilePart)
            timeManager:GetParticles():AbsoluteEnable(projectilePart)
        end

        VFXMaid:Add(projectile.Fire({

            Projectile = projectilePart,
            Start = data.Start,
            End = data.Finish,
            Speed = data.Speed,
            TimeManager = timeManager,
            Height = data.Height or 6,
            RandomOffset = data.RandomOffset,
            ControlPoint = data.ControlPoint,

            OnHit = function(hitPosition)
                if data.Impact then
                    local impact = VFXCreationForBasicStuff(data.Impact, CFrame.new(hitPosition))

                    if data.ImpactScale then
                        SkillVFXUtils:TweenNumber(
                            params,
                            impact:GetScale(),
                            rng:NextNumber(data.ImpactScale.Min, data.ImpactScale.Max),
                            TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                            function(scale)
                                impact:ScaleTo(scale)
                            end
                        )
                    end

                    timeManager:GetParticles():AbsoluteEmit(impact)
                end

                if data.SecondaryExplosion then
                    FireSmallFireworks(hitPosition)
                end
            end
        }))
    end

    FireSmallFireworks = function(position)
        for i = 1, rng:NextInteger(8, 12) do
            local target = position + Vector3.new(rng:NextNumber(-11, 11), -1.5, rng:NextNumber(-11, 11))

            FireBezierProjectile({
                Mesh = Meshes.FireWorkProjectile,

                Start = position,
                Finish = target,

                Height = rng:NextNumber(4, 8),
                Speed = rng:NextNumber(20, 35),

                Impact = Meshes.SmallDirty,
                ImpactScale = { Min = 1.5, Max = 2.0 }
            })
        end
    end

    local eventsThread = {
        {
            Time = 0.217,
            action = function()
                local charge = VFXCreationForBasicStuff(Meshes.Charge, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(charge)
            end
        },

        {
            Time = 0.817,
            action = function()
                local Dash = VFXCreationForBasicStuff(Meshes.Dash, rt.CFrame)

                local positions = Formation.Circle({
                    Origin = rt.CFrame * CFrame.new(0, 2, 0),
                    Radius = 3,
                    Count = 10,
                    Height = -2,
                    Randomness = 0.5,
                    Plane = "VerticalZ"
                })

                for i, position in ipairs(positions) do
                    VFXMaid:Add(task.delay((i - 1) * 0.01 + rng:NextNumber(0, 0.03), function()
                        local orb = VFXCreationForBasicStuff(Meshes.OrbProjectile, CFrame.new(position))

                        timeManager:GetParticles():AbsoluteEmit(orb)
                        timeManager:GetParticles():AbsoluteEnable(orb)

                        SkillVFXUtils:TweenNumber(
                            params,
                            orb:GetScale(),
                            0.75,
                            TweenInfo.new(0.85, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                            function(scale)
                                orb:ScaleTo(scale)
                            end
                        )

                        local startPos = orb:GetPivot().Position
                        local randomTarget = TargetPosition
                            + Vector3.new(rng:NextNumber(-6, 6), -1.5, rng:NextNumber(-6, 6))
                        local OrbFlight = 1.5

                        local windup = startPos
                            + awayFromTarget * rng:NextNumber(35, 42)
                            + Vector3.new(rng:NextNumber(-4, 4), rng:NextNumber(3, 7), rng:NextNumber(-4, 4))

                        local flightTime = OrbFlight + rng:NextNumber(0, 0.25)
                        local flightLength = bezier.Length(startPos, windup, randomTarget)

                        FireBezierProjectile({
                            Projectile = orb,
                            Start = startPos,
                            Finish = randomTarget,
                            ControlPoint = windup,
                            Speed = flightLength / flightTime,
                            Impact = Meshes.OrbExplosionImpacts,
                            ImpactScale = { Min = 0.65, Max = 1.0 }
                        })
                    end))
                end

                rushTween:Play()

                timeManager:GetParticles():AbsoluteEmit(Dash)
            end
        },

        {
            Time = 1.233,
            action = function()
                local Punch = VFXCreationForBasicStuff(Meshes.Punch, rt.CFrame)

                timeManager:GetParticles():AbsoluteEmit(Punch)
            end
        },

        {
            Time = 2.000,
            action = function()
                returnTween:Play()
            end
        },

        {
            Time = 4.050,
            action = function()
                local DirtyBoom1 = VFXCreationForBasicStuff(Meshes.Dirty, TargetRootPartCFrame)

                timeManager:GetParticles():AbsoluteEmit(DirtyBoom1)
            end
        },

        {
            Time = 4.150,
            action = function()
                FireSmallFireworks(TargetPosition)
            end
        }
    }

    VFXMaid:Add(Timeline.Play(timeManager, eventsThread))

    task.wait(5.8)
end

return Skill
