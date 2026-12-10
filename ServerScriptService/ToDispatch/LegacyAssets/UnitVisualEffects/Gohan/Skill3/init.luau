-- Gohan attack 3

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
local rng = Random.new()

local handOffset = Vector3.new(0, -1, 0)

local window = 1.25
local orbInterval = 0.03
local orbJitter = 0.025
local orbSpeed = 110
local aoeRadius = 5
local aoeHeight = 3

-- Skill
local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local TweenInfo = timeManager.TweenInfo
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame
    local TargetPosition = TargetRootPartCFrame.Position
    local VFXMaid = params.VFXMaid
    local _rt = unit:WaitForChild("HumanoidRootPart")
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

    local armAttachment = Instance.new("Attachment")
    armAttachment.Position = handOffset
    armAttachment.Parent = rightArm
    VFXMaid:Add(armAttachment)

    local function FireBezierProjectile(data)
        local projectilePart = data.Projectile

        if not projectilePart then
            projectilePart = VFXCreationForBasicStuff(data.Mesh, CFrame.new(data.Start), data.Parent)
            timeManager:GetParticles():AbsoluteEmit(projectilePart)
            timeManager:GetParticles():AbsoluteEnable(projectilePart)
        end

        local pew = Projectile.Fire({
            Projectile = projectilePart,
            Start = data.Start,
            End = data.Finish,
            Speed = data.Speed,
            Height = data.Height or 6,
            TimeManager = timeManager,
            RandomOffset = data.RandomOffset,
            ControlPoint = data.ControlPoint,
            Cone = data.Cone
        })

        VFXMaid:Add(pew)
        return pew
    end

    local aoeCentre = TargetPosition

    local function spawnOrb()
        local orb = VFXCreationForBasicStuff(Meshes.Orb, armAttachment.WorldCFrame)
        timeManager:GetParticles():AbsoluteEmit(orb)
        timeManager:GetParticles():AbsoluteEnable(orb)

        local landing = aoeCentre
            + Vector3.new(
                rng:NextNumber(-aoeRadius, aoeRadius),
                rng:NextNumber(0, aoeHeight),
                rng:NextNumber(-aoeRadius, aoeRadius)
            )

        FireBezierProjectile({
            Projectile = orb,
            Start = armAttachment.WorldPosition,
            Finish = landing,
            Speed = orbSpeed,
            Cone = { Spread = 8, Drop = 1.5, Bias = 0.2, Random = rng }
        })
    end

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill3, Enum.AnimationPriority.Action, false)
    VFXMaid:GiveTasks(animationTrack)

    local soundInstance = Sounds:FindFirstChildOfClass("Sound")
    if soundInstance then
        local sound = timeManager:PlaySound(unit.PrimaryPart, soundInstance, true)
        VFXMaid:GiveTasks(sound)
    end

    VFXMaid:Add(Timeline.Play(timeManager, {

        {
            Time = 0.00,
            action = function()
                local charge = VFXCreationForBasicStuff(Meshes.Charge, armAttachment.WorldCFrame)

                local root = charge:FindFirstChild("Root")
                if root then
                    root.Anchored = false

                    local weld1 = Instance.new("WeldConstraint")
                    weld1.Part0 = rightArm
                    weld1.Part1 = root
                    weld1.Parent = root
                end

                timeManager:GetParticles():AbsoluteEmit(charge)
            end
        },

        {
            Time = 2.967,
            action = function()
                local shooting = VFXCreationForBasicStuff(Meshes.Start, UnitRootPartCFrame)
                timeManager:GetParticles():AbsoluteEmit(shooting)

                local impacts = VFXCreationForBasicStuff(Meshes.ExplosionBarrage, CFrame.new(aoeCentre))
                timeManager:GetParticles():AbsoluteEnable(impacts)

                local orbCount = math.max(1, math.floor(window / orbInterval))

                for i = 1, orbCount do
                    local delayFor = (i - 1) * orbInterval + rng:NextNumber(0, orbJitter)

                    VFXMaid:Add(task.delay(delayFor, spawnOrb))
                end

                VFXMaid:Add(task.delay(window, function()
                    timeManager:GetParticles():AbsoluteDisable(impacts)
                end))
            end
        },

        {
            Time = 4.400,
            action = function()
                local ending = VFXCreationForBasicStuff(Meshes.ExplosionEnd, CFrame.new(aoeCentre))
                timeManager:GetParticles():AbsoluteEmit(ending)
            end
        }
    }))

    task.wait(5.6)
end

return Skill
