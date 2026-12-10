-- Vegeta energy blast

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
local projectile = require(Modules.Projectile)
local Timeline = require(Modules.Timeline)

-- Skill
local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local TweenInfo = timeManager.TweenInfo
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame
    local VFXMaid = params.VFXMaid
    local rt = unit:WaitForChild("HumanoidRootPart")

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

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action, false)
    VFXMaid:GiveTasks(animationTrack)

    local soundInstance = Sounds:FindFirstChildOfClass("Sound")
    if soundInstance then
        local sound = timeManager:PlaySound(unit.PrimaryPart, soundInstance, true)
        VFXMaid:GiveTasks(sound)
    end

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

            OnHit = function(hitPosition)
                if data.Impact then
                    local impact = VFXCreationForBasicStuff(data.Impact, CFrame.new(hitPosition))

                    timeManager:GetParticles():AbsoluteEmit(impact)
                end
            end
        }))
    end

    local eventsThread = {
        {
            Time = 0.600,
            action = function()
                local orbOffset = (UnitRootPartCFrame.LookVector * 3)
                    + (UnitRootPartCFrame.UpVector * 1)
                    + (UnitRootPartCFrame.RightVector * 0)

                local start = VFXCreationForBasicStuff(Meshes.Start, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(start)

                FireBezierProjectile({
                    Mesh = Meshes.Orb,
                    Start = UnitRootPartCFrame.Position + orbOffset,
                    Finish = (TargetRootPartCFrame * CFrame.new(0, -1.5, 0)).Position,
                    Height = 2,
                    Speed = 80,
                    Impact = Meshes.Impact
                })
            end
        }
    }

    VFXMaid:Add(Timeline.Play(timeManager, eventsThread))

    task.wait(2.05)
end

return Skill
