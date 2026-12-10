-- Burns 3

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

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
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

-- Tunables
local jumpHeight = 4
local spawnPos = Vector3.new(-0, -1.5, -0)
local spawnPos2 = Vector3.new(-0.087, -1.485, -0.488)
local spinTime = 4
local _groundTime = 0.05
local sinkDepth = 10
local sinkTime = 0.25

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
    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local playingSound = timeManager:PlaySound(rt, sound, true)
        VFXMaid:Add(playingSound)
    end
    local startPoint = unit:GetPivot()

    local cyclone
    local spinPart
    local rate = 0
    local spin

    local magnitude = (UnitRootPartCFrame.Position - TargetRootPartCFrame.Position).Magnitude * 0.95
    local pivotPosition = UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * magnitude)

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

    local spinAngle = 0
    local spinBaseCF

    local spinConn
    spinConn = RunService.Heartbeat:Connect(function(dt)
        if not spinPart or not spinPart.Parent or not spinBaseCF then
            return
        end
        spinAngle += math.rad(rate) * dt * timeManager.Speed
        spinPart.CFrame = spinBaseCF * CFrame.Angles(0, spinAngle, 0)
    end)
    VFXMaid:Add(spinConn)

    local function placeGround(cf)
        if cyclone then
            cyclone:PivotTo(cf * CFrame.new(spawnPos))
        end
        spinBaseCF = cf * CFrame.new(spawnPos)
    end

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill3, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    VFXMaid:Add(Timeline.Play(timeManager, {

        {
            Time = 0.383,
            action = function()
                cyclone = VFXCreationForBasicStuff(Meshes.Cyclone, rt.CFrame * CFrame.new(spawnPos))
                timeManager:GetParticles():AbsoluteEnable(cyclone)

                spin = VFXCreationForBasicStuff(Meshes.Spin, rt.CFrame * CFrame.new(spawnPos))
                spinPart = spin:FindFirstChild("Part", true) or spin.PrimaryPart
                spinBaseCF = spinPart.CFrame

                rate = 2880 / spinTime
                SkillVFXUtils:TweenNumber(params, rate, 0, TweenInfo.new(spinTime, Enum.EasingStyle.Linear), function(v)
                    rate = v
                end)
                timeManager:GetParticles():AbsoluteEnable(spin)
            end
        },

        {
            Time = 1.200,
            action = function()
                local fromCF = rt.CFrame
                local downCF = fromCF - Vector3.new(0, sinkDepth, 0)

                SkillVFXUtils:TweenNumber(
                    params,
                    0,
                    1,
                    TweenInfo.new(sinkTime, Enum.EasingStyle.Quart, Enum.EasingDirection.In),
                    function(alpha)
                        placeGround(fromCF:Lerp(downCF, alpha))
                    end
                )
            end
        },

        {
            Time = 1.200 + sinkTime,
            action = function()
                local toCF = pivotPosition
                local downCF = toCF - Vector3.new(0, sinkDepth, 0)
                placeGround(downCF)

                SkillVFXUtils:TweenNumber(
                    params,
                    0,
                    1,
                    TweenInfo.new(0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
                    function(alpha)
                        placeGround(downCF:Lerp(toCF, alpha))
                    end
                )
            end
        },

        {
            Time = 1.467,
            action = function()
                local charge = VFXCreationForBasicStuff(Meshes.Charge, rt.CFrame)
                weld1 = Instance.new("WeldConstraint") -- alternatively just perma weld them on the model :D
                weld1.Part0 = rt
                weld1.Part1 = charge.Root
                weld1.Parent = charge.Root
                VFXMaid:Add(weld1)
                timeManager:GetParticles():AbsoluteEmit(charge)

                local fromCF = unit:GetPivot()
                local toCF = pivotPosition

                SkillVFXUtils:TweenNumber(params, 0, 1, TweenInfo.new(0.65, Enum.EasingStyle.Linear), function(alpha)
                    local ease = TweenService:GetValue(alpha, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
                    local rot = fromCF.Rotation:Lerp(toCF.Rotation, ease)
                    local flat = fromCF.Position:Lerp(toCF.Position, ease)
                    local arc = Vector3.new(0, math.sin(alpha * math.pi) * jumpHeight, 0)
                    unit:PivotTo(CFrame.new(flat + arc) * rot)
                end)
                timeManager:GetParticles():AbsoluteDisable(spin)
            end
        },

        {
            Time = 2.217,
            action = function()
                local boom = VFXCreationForBasicStuff(Meshes.Boom, rt.CFrame + spawnPos2)
                timeManager:GetParticles():AbsoluteDisable(cyclone)
                timeManager:GetParticles():AbsoluteEmit(boom)
            end
        },

        {
            Time = 4.633,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
                unit:PivotTo(startPoint)
            end
        },

        {
            Time = 4.633 + 0.06,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
            end
        }
    }))
    task.wait(4.633 + 0.06)
end

return Skill
