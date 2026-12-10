-- Gohan ability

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
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))
local Timeline = require(Modules.Timeline)

-- Tunables
local handOffset = Vector3.new(0, -0.6, 0)
local lead = 6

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
    local returnPoint = rt.CFrame

    local rArm = unit:WaitForChild("Right Arm")

    local toTarget = TargetPosition - returnPoint.Position
    local flatAim = Vector3.new(toTarget.X, 0, toTarget.Z)

    if flatAim.Magnitude < 0.01 then
        local look = returnPoint.LookVector
        flatAim = Vector3.new(look.X, 0, look.Z)
    end

    flatAim = flatAim.Unit
    local aimRot = CFrame.lookAt(Vector3.zero, flatAim).Rotation
    local outPoint = returnPoint + (flatAim * lead)

    local charge
    local beam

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
    armAttachment.Parent = rArm
    VFXMaid:Add(armAttachment)

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill4, Enum.AnimationPriority.Action, false)
    VFXMaid:GiveTasks(animationTrack)

    local soundInstance = Sounds:FindFirstChildOfClass("Sound")
    if soundInstance then
        local sound = timeManager:PlaySound(unit.PrimaryPart, soundInstance, true)
        VFXMaid:GiveTasks(sound)
    end

    VFXMaid:Add(Timeline.Play(timeManager, {
        {
            Time = 0.383,
            action = function()
                charge = VFXCreationForBasicStuff(Meshes.Charge, armAttachment.WorldCFrame)

                VFXMaid:Add(RunService.RenderStepped:Connect(function()
                    charge:PivotTo(armAttachment.WorldCFrame)
                end))

                timeManager:GetParticles():AbsoluteEnable(charge)
            end
        },

        {
            Time = 1.5,
            action = function()
                SkillVFXUtils:TweenNumber(
                    params,
                    charge:GetScale(),
                    0.45,
                    TweenInfo.new(0.05, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                    function(scale)
                        charge:ScaleTo(scale)
                    end
                )

                beam = VFXCreationForBasicStuff(Meshes.Beam, CFrame.new(armAttachment.WorldPosition) * aimRot)
                timeManager:GetParticles():AbsoluteEnable(beam)

                VFXMaid:Add(RunService.RenderStepped:Connect(function()
                    beam:PivotTo(CFrame.new(armAttachment.WorldPosition) * aimRot)
                end))
            end
        },

        {
            Time = 1.833,
            action = function()
                local tween = timeManager.TweenService:Create(
                    rt,
                    TweenInfo.new(9.934, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                    { CFrame = outPoint }
                )
                tween:Play()
                VFXMaid:Add(tween)
            end
        },

        {
            Time = 2.5,
            action = function()
                timeManager:AdjustSpeed(animationTrack, 0)
            end
        },

        {
            Time = 10.2,
            action = function()
                timeManager:AdjustSpeed(animationTrack, 1)
            end
        },

        {
            Time = 5.85,
            action = function()
                SkillVFXUtils:TweenNumber(
                    params,
                    charge:GetScale(),
                    0.65,
                    TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                    function(scale)
                        charge:ScaleTo(scale)
                    end
                )
            end
        },

        {
            Time = 8.75,
            action = function()
                SkillVFXUtils:TweenNumber(
                    params,
                    charge:GetScale(),
                    0.85,
                    TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                    function(scale)
                        charge:ScaleTo(scale)
                    end
                )
            end
        },

        {
            Time = 11.5,
            action = function()
                timeManager:GetParticles():AbsoluteDisable(charge)
                timeManager:GetParticles():AbsoluteDisable(beam)

                local beamEnd = beam:FindFirstChild("BeamGround")
                local shockwaveCF = beamEnd and beamEnd:GetPivot() or armAttachment.WorldCFrame

                local impact = VFXCreationForBasicStuff(Meshes.Impact, shockwaveCF)
                timeManager:GetParticles():AbsoluteEmit(impact)
            end
        },

        {
            Time = 12.433,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
                local tween = timeManager.TweenService:Create(
                    rt,
                    TweenInfo.new(0.05, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                    { CFrame = rt.CFrame + Vector3.new(0, -10, 0) }
                )
                tween:Play()
                VFXMaid:Add(tween)
            end
        },

        {
            Time = 12.567,
            action = function()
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
            Time = 12.617,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
            end
        }
    }))

    task.wait(13.2)
end

return Skill
