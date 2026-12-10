-- Joker 1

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
local flightTime = 0.45
local spawnOffset = Vector3.new(0, -1.5, 0)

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
    local arm = unit:FindFirstChild("Right Arm")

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

    local cards = {}
    local spins = {}

    VFXMaid:Add(Timeline.Play(timeManager, {

        {
            Time = 0.000,
            action = function()
                local charge = VFXCreationForBasicStuff(Meshes.Start, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(charge)
            end
        },

        {
            Time = 0.600,
            action = function()
                local handPosition = arm and (arm.CFrame * CFrame.new(0, -1, 0)).Position or rt.CFrame.Position
                local handCF =
                    CFrame.lookAt(handPosition, Vector3.new(TargetPosition.X, handPosition.Y, TargetPosition.Z))
                for i = 1, 4 do
                    local angle = math.rad(-45 + (i - 1) * 30)
                    local card = VFXCreationForBasicStuff(
                        Meshes.Card,
                        handCF * CFrame.Angles(0, 0, angle) * CFrame.new(0, 0.9, 0) * CFrame.Angles(0, math.rad(-90), 0)
                    )
                    timeManager:GetParticles():AbsoluteEmit(card:FindFirstChild("SpawnImpact"))
                    timeManager:GetParticles():AbsoluteEnable(card:FindFirstChild("VFX"))
                    cards[i] = card
                    spins[i] = angle
                end
            end
        },

        {
            Time = 1.633,
            action = function()
                local launch = VFXCreationForBasicStuff(Meshes.Launch, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(launch)

                local heights = { 6, -6, 0, 0 }
                local sides = { 0, 0, 6, -6 }

                for i, card in ipairs(cards) do
                    timeManager:GetParticles():AbsoluteEnable(card:FindFirstChild("VFX Trail"))

                    local startPosition = card:GetPivot().Position
                    local flatDirection = ((TargetPosition - startPosition) * Vector3.new(1, 0, 1)).Unit
                    local sideDirection = flatDirection:Cross(Vector3.new(0, 1, 0))
                    local controlPoint = startPosition:Lerp(TargetPosition, 0.5)
                        + Vector3.new(0, heights[i], 0)
                        + sideDirection * sides[i]
                    local startTime = timeManager.Time
                    local lastPosition = startPosition

                    local flight
                    flight = RunService.Heartbeat:Connect(function()
                        local alpha = math.clamp((timeManager.Time - startTime) / flightTime, 0, 1)
                        local position = (1 - alpha) ^ 2 * startPosition
                            + 2 * (1 - alpha) * alpha * controlPoint
                            + alpha ^ 2 * TargetPosition
                        local travelled = position - lastPosition
                        if travelled.Magnitude > 0.001 then
                            card:PivotTo(
                                CFrame.lookAt(position, position + travelled)
                                    * CFrame.Angles(-math.pi / 2, 0, 0)
                                    * CFrame.Angles(0, spins[i], 0)
                            )
                        end
                        lastPosition = position
                        if alpha >= 1 then
                            flight:Disconnect()
                        end
                    end)
                    VFXMaid:Add(flight)
                end
            end
        },

        {
            Time = 1.633 + flightTime,
            action = function()
                for _, card in ipairs(cards) do
                    card:Destroy()
                end
                local explosion = VFXCreationForBasicStuff(Meshes.EndImpact, CFrame.new(TargetPosition) + spawnOffset)
                timeManager:GetParticles():AbsoluteEmit(explosion)
            end
        }
    }))

    task.wait(1.633 + flightTime)
end

return Skill
