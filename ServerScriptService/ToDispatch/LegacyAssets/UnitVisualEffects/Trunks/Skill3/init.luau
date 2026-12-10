-- Trunks slashing barrage

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))
local Motion = require(Shared:WaitForChild("SchimleFXUtils"))
local Projectile = Motion.Projectile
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
    local startingPoint = rt.CFrame

    local lArm = unit:WaitForChild("Left Arm")

    local returnTween =
        TweenService:Create(rt, TweenInfo.new(0.05, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
            CFrame = startingPoint
        })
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

    local function FireBezierProjectile(data)
        if not data.Start then
            return
        end

        if not data.Mesh then
            return
        end

        local projectilePart = VFXCreationForBasicStuff(data.Mesh, CFrame.new(data.Start), data.Parent)
        timeManager:GetParticles():AbsoluteEmit(projectilePart)
        timeManager:GetParticles():AbsoluteEnable(projectilePart)

        Projectile.Fire({
            Projectile = projectilePart,

            Start = data.Start,
            End = data.Finish,

            Speed = data.Speed,

            TimeManager = timeManager,

            Height = data.Height or 6,
            RandomOffset = data.RandomOffset,

            OnHit = function(hitPosition)
                local impact = VFXCreationForBasicStuff(data.Impact, CFrame.new(hitPosition))

                timeManager:GetParticles():AbsoluteEmit(impact)
            end
        })
    end

    local ballOffset = CFrame.new(-0.265, 0.031, -5.377)
    local bigBall

    local eventsThread = {
        {
            Time = 0.000,
            action = function()
                local charge1 = VFXCreationForBasicStuff(Meshes.Charge, rt.CFrame)
                local smallBall = VFXCreationForBasicStuff(Meshes.EnergyOrb, rt.CFrame)
                local weld1 = Instance.new("WeldConstraint")
                weld1.Part0 = lArm
                weld1.Part1 = smallBall:WaitForChild("EnergyOrb")
                weld1.Parent = smallBall:WaitForChild("EnergyOrb")

                timeManager:GetParticles():AbsoluteEmit(charge1)
                timeManager:GetParticles():AbsoluteEmit(smallBall)
            end
        },

        {
            Time = 0.967,
            action = function()
                bigBall = VFXCreationForBasicStuff(Meshes.ShowFirstOrb, rt.CFrame * ballOffset)

                timeManager:GetParticles():AbsoluteEmit(bigBall)
            end
        },

        {
            Time = 1.683,
            action = function()
                local slash1 = VFXCreationForBasicStuff(Meshes.Slash1, rt.CFrame)

                timeManager:GetParticles():AbsoluteEmit(slash1)

                SkillVFXUtils:TweenNumber(
                    params,
                    bigBall:GetScale(),
                    1.3,
                    TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                    function(scale)
                        bigBall:ScaleTo(scale)
                    end
                )
            end
        },

        {
            Time = 2.000,
            action = function()
                local slash2 = VFXCreationForBasicStuff(Meshes.Slash2, rt.CFrame)

                timeManager:GetParticles():AbsoluteEmit(slash2)

                SkillVFXUtils:TweenNumber(
                    params,
                    bigBall:GetScale(),
                    1.8,
                    TweenInfo.new(0.06, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                    function(scale)
                        bigBall:ScaleTo(scale)
                    end
                )
            end
        },

        {
            Time = 2.283,
            action = function()
                local charge2 = VFXCreationForBasicStuff(Meshes.Charge2, rt.CFrame)

                timeManager:GetParticles():AbsoluteEmit(charge2)
            end
        },

        {
            Time = 2.667,
            action = function()
                local slashFinal = VFXCreationForBasicStuff(Meshes.LastSlash, rt.CFrame)

                timeManager:GetParticles():AbsoluteEmit(slashFinal)

                FireBezierProjectile({
                    Mesh = Meshes.Orb,
                    Impact = Meshes.Impact,

                    Start = bigBall:GetPivot().Position,
                    Finish = TargetPosition + Vector3.new(0, -1.5, 0),

                    Height = 2.5,

                    Speed = 55
                })
            end
        }
    }

    local startTime = timeManager.Time

    for _, event in ipairs(eventsThread) do
        while timeManager.Time - startTime < event.Time do
            task.wait()
        end

        event.action()
    end

    task.wait(3.75)
end

return Skill
