-- Benimaru 3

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

-- Tunables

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
    local broom = unit:FindFirstChild("Broom 1")
    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local playingSound = timeManager:PlaySound(rt, sound, true)
        VFXMaid:Add(playingSound)
    end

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

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill3, Enum.AnimationPriority.Action3, false)
    local animationTrack2 = broom
            and timeManager:PlayAnimation(broom, Animations.BroomSkill3, Enum.AnimationPriority.Action3, false)
        or nil
    VFXMaid:GiveTasks(animationTrack, animationTrack2)

    local startCF, groundPosition
    local broomRigs = {}
    local broomData = {
        { offset = Vector3.new(-5, 4, -5), handoff = 2.8, flightTime = 0.283 },
        { offset = Vector3.new(1, 1, -5), handoff = 3.367, flightTime = 0.216 },
        { offset = Vector3.new(6, 4.5, -5), handoff = 3.633, flightTime = 0.367 },
        { offset = Vector3.new(-3, 3.3, -5), handoff = 4.117, flightTime = 0.183 }
    }

    local events = {

        {
            Time = 0.000,
            action = function()
                startCF = rt.CFrame
                groundPosition = TargetPosition + Vector3.new(0, -1.5, 0)
                for i = 1, #broomData do
                    local rig = VFXCreationForBasicStuff(
                        Meshes["Broom " .. (i + 1)],
                        startCF * CFrame.Angles(0, math.rad(180), 0)
                    )
                    VFXMaid:GiveTasks(
                        timeManager:PlayAnimation(
                            rig,
                            Animations["Broom " .. (i + 1)],
                            Enum.AnimationPriority.Action3,
                            false
                        )
                    )
                    broomRigs[i] = rig
                end
            end
        },

        {
            Time = 0.367,
            action = function()
                local jump = VFXCreationForBasicStuff(Meshes.Jump, startCF)
                timeManager:GetParticles():AbsoluteEmit(jump)
            end
        }
    }

    for i, data in ipairs(broomData) do
        table.insert(events, {
            Time = data.handoff,
            action = function()
                local rig = broomRigs[i]
                local startPosition = (startCF * CFrame.new(data.offset)).Position
                local facing =
                    CFrame.lookAt(groundPosition, Vector3.new(startCF.Position.X, groundPosition.Y, startCF.Position.Z))
                local landPosition = groundPosition
                    + (facing * CFrame.Angles(0, math.rad(-75 + (i - 1) * 50), 0)).LookVector * 6
                local controlPoint = startPosition:Lerp(landPosition, 0.5) + Vector3.new(0, 4, 0)
                local startTime = timeManager.Time
                local lastPosition = startPosition

                local flight
                flight = RunService.Heartbeat:Connect(function()
                    local alpha = math.clamp((timeManager.Time - startTime) / data.flightTime, 0, 1)
                    local position = (1 - alpha) ^ 2 * startPosition
                        + 2 * (1 - alpha) * alpha * controlPoint
                        + alpha ^ 2 * landPosition
                    local travelled = position - lastPosition
                    if travelled.Magnitude > 0.001 then
                        rig:PivotTo(CFrame.lookAt(position, position + travelled) * CFrame.Angles(0, math.rad(180), 0))
                    end
                    lastPosition = position
                    if alpha >= 1 then
                        flight:Disconnect()
                        local impact = VFXCreationForBasicStuff(Meshes.Explosion, CFrame.new(landPosition))
                        timeManager:GetParticles():AbsoluteEmit(impact)
                        rig:Destroy()
                    end
                end)
                VFXMaid:Add(flight)
            end
        })
    end

    VFXMaid:Add(Timeline.Play(timeManager, events))
    task.wait(4.3 + 0.06)
end

return Skill
