-- Griffith 1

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
local Projectile = require(Modules.Projectile)
local Timeline = require(Modules.Timeline)

-- Tunables
local handOffset = Vector3.new(0, -1.25, 0)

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
    local baseCFrame = rt.CFrame
    local rightArm = unit:WaitForChild("Right Arm")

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

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local sound = timeManager:PlaySound(rt, sound, true)
        VFXMaid:Add(sound)
    end

    local function FireBezierProjectile(data)
        local projectilePart = data.Projectile

        if not projectilePart then
            projectilePart = VFXCreationForBasicStuff(data.Mesh, CFrame.new(data.Start), data.Parent)

            timeManager:GetParticles():AbsoluteEmit(projectilePart)
            timeManager:GetParticles():AbsoluteEnable(projectilePart)
        end

        VFXMaid:Add(Projectile.Fire({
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

    local armAttachment = Instance.new("Attachment")
    armAttachment.Position = handOffset
    armAttachment.Parent = rightArm
    VFXMaid:Add(armAttachment)

    local newPosition = rt.Position + Vector3.new(0, 2, 0)

    local targetPosition = TargetRootPartCFrame.Position

    local flatTarget = Vector3.new(targetPosition.X, newPosition.Y, targetPosition.Z)

    local destination = CFrame.lookAt(newPosition, flatTarget)

    VFXMaid:Add(Timeline.Play(timeManager, {
        {
            Time = 0.350,
            action = function()
                local tween =
                    TweenService:Create(rt, TweenInfo.new(0.30, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
                        CFrame = destination
                    })
                VFXMaid:Add(tween)
                tween:Play()
            end
        },

        {
            Time = 0.40,
            action = function()
                local ground = VFXCreationForBasicStuff(Meshes.Ground, baseCFrame)
                timeManager:GetParticles():AbsoluteEmit(ground)
            end
        },

        {
            Time = 1.667,
            action = function()
                local startUp = VFXCreationForBasicStuff(Meshes.Charge, armAttachment.WorldCFrame)
                timeManager:GetParticles():AbsoluteEmit(startUp)
            end
        },

        {
            Time = 2.633,
            action = function()
                FireBezierProjectile({
                    Mesh = Meshes.Shot,
                    Start = armAttachment.WorldPosition,
                    Finish = (TargetRootPartCFrame * CFrame.new(0, -1.5, 0)).Position,
                    Height = 0,
                    Speed = 100,
                    Impact = Meshes.Explosion
                })
            end
        },

        {
            Time = 3.200,
            action = function()
                local tween =
                    TweenService:Create(rt, TweenInfo.new(0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
                        CFrame = baseCFrame
                    })
                VFXMaid:Add(tween)
                tween:Play()
            end
        }
    }))
    task.wait(3.2)
end

return Skill
