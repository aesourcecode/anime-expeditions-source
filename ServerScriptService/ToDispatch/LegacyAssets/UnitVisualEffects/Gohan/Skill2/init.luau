-- Gohan attack 2

local RunService = game:GetService("RunService")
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
local Timeline = require(Modules.Timeline)

local beamLength = 42
local minHeight = 8
local groundDrop = Vector3.new(0, -1.5, 0)
local handOffset = Vector3.new(0, -1.25, 0)

local aimPitch = math.rad(30)
local aimYaw = math.rad(0)
local aimRoll = math.rad(0)

local maxPitch = math.rad(90)

local function faceTowards(position, targetPos, pitchLimit, fallbackCF)
    local delta = targetPos - position
    local flat = Vector3.new(delta.X, 0, delta.Z)

    local yawCF = flat.Magnitude > 0.01 and CFrame.lookAt(position, position + flat)
        or CFrame.new(position) * fallbackCF.Rotation

    local elevation = math.atan2(delta.Y, flat.Magnitude)
    elevation = math.clamp(elevation, -pitchLimit, pitchLimit)

    return yawCF * CFrame.Angles(elevation, 0, 0)
end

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
    local rt = unit:WaitForChild("HumanoidRootPart")
    local rightArm = unit:WaitForChild("Right Arm")

    local returnPoint = rt.CFrame
    local impactPoint = TargetPosition + groundDrop

    local hoverXZ = Vector3.new(returnPoint.Position.X, impactPoint.Y, returnPoint.Position.Z)

    local h = (hoverXZ - impactPoint).Magnitude

    local maxH = math.sqrt(math.max(beamLength ^ 2 - minHeight ^ 2, 0))

    if h > maxH then
        local outward = hoverXZ - impactPoint
        outward = outward.Magnitude > 0.01 and outward.Unit or Vector3.new(0, 0, 1)

        hoverXZ = impactPoint + outward * maxH
        h = maxH
    end

    local v = math.sqrt(math.max(beamLength ^ 2 - h ^ 2, 0))

    local muzzlePoint = hoverXZ + Vector3.new(0, v, 0)
    local highPoint = faceTowards(muzzlePoint, impactPoint, maxPitch, returnPoint)
        * CFrame.Angles(aimPitch, aimYaw, aimRoll)

    local armAttachment = Instance.new("Attachment")
    armAttachment.Position = handOffset
    armAttachment.Parent = rightArm
    VFXMaid:Add(armAttachment)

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

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill2, Enum.AnimationPriority.Action, false)
    VFXMaid:GiveTasks(animationTrack)

    local soundInstance = Sounds:FindFirstChildOfClass("Sound")
    if soundInstance then
        local sound = timeManager:PlaySound(unit.PrimaryPart, soundInstance, true)
        VFXMaid:GiveTasks(sound)
    end

    VFXMaid:Add(Timeline.Play(timeManager, {

        {
            Time = 0.250,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame)
                local charge = VFXCreationForBasicStuff(Meshes.Charge, armAttachment.WorldCFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
                timeManager:GetParticles():AbsoluteEmit(charge)

                VFXMaid:Add(RunService.RenderStepped:Connect(function()
                    charge:PivotTo(armAttachment.WorldCFrame)
                end))

                local tween = timeManager.TweenService:Create(
                    rt,
                    TweenInfo.new(0.05, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                    { CFrame = highPoint }
                )
                tween:Play()
                VFXMaid:Add(tween)
            end
        },

        {
            Time = 0.3,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp2, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
            end
        },

        {
            Time = 1.317,
            action = function()
                local muzzlePos = armAttachment.WorldPosition
                local dir = (impactPoint - muzzlePos).Unit

                local up = math.abs(dir.Y) > 0.99 and Vector3.new(0, 0, 1) or Vector3.new(0, 1, 0)

                local beamCF = CFrame.lookAt(muzzlePos, impactPoint, up)

                local beam = VFXCreationForBasicStuff(Meshes.Beam, beamCF)
                local beamGround = VFXCreationForBasicStuff(Meshes.BeamGround, CFrame.new(impactPoint))

                timeManager:GetParticles():AbsoluteEmit(beam)
                timeManager:GetParticles():AbsoluteEmit(beamGround)
            end
        },

        {
            Time = 2.217,
            action = function()
                local explosion = VFXCreationForBasicStuff(Meshes.Explosion, CFrame.new(impactPoint))
                timeManager:GetParticles():AbsoluteEmit(explosion)
            end
        },

        {
            Time = 2.500,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp2, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
                local tween = timeManager.TweenService:Create(
                    rt,
                    TweenInfo.new(0.05, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                    { CFrame = returnPoint }
                )
                tween:Play()
                VFXMaid:Add(tween)
            end
        },

        {
            Time = 2.550,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
            end
        }
    }))

    task.wait(3.05)
end

return Skill
