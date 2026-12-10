-- Joker 2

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
    local returnPoint = unit:GetPivot()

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

    local animationTrack =
        timeManager:PlayAnimation(unit, Animations:FindFirstChild("Skill2 p1"), Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    VFXMaid:Add(Timeline.Play(timeManager, {

        {
            Time = 0.750,
            action = function()
                local charge = VFXCreationForBasicStuff(Meshes.Pre, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(charge)
            end
        },

        {
            Time = 1.533,
            action = function()
                local travelVFX = VFXCreationForBasicStuff(Meshes.Travel, UnitRootPartCFrame)
                local ribbonPart = travelVFX:FindFirstChild("Part")
                local startPosition = ribbonPart.Position
                unit:PivotTo(returnPoint * CFrame.new(0, -150, 0))
                timeManager:GetParticles():AbsoluteEmit(travelVFX)
                timeManager:GetParticles():AbsoluteEnable(travelVFX)
                local orbitCenter = TargetPosition + Vector3.new(0, 2, 0)
                local entryVector = (startPosition - orbitCenter) * Vector3.new(1, 0, 1)
                local entryAngle = math.atan2(-entryVector.Z, entryVector.X)
                local entryPosition = orbitCenter + Vector3.new(math.cos(entryAngle), 0, -math.sin(entryAngle)) * 6
                local weaveSide = ((entryPosition - startPosition) * Vector3.new(1, 0, 1)).Unit:Cross(
                    Vector3.new(0, 1, 0)
                )
                local startTime = timeManager.Time
                local lastPosition = startPosition

                local ribbon
                ribbon = RunService.Heartbeat:Connect(function()
                    local alpha = math.clamp((timeManager.Time - startTime) / 0.7, 0, 1)
                    local position
                    if alpha < 0.4 then
                        local t = alpha / 0.4
                        position = startPosition:Lerp(entryPosition, t) + weaveSide * math.sin(t * math.pi * 2) * 1.1
                    else
                        local t = (alpha - 0.4) / 0.6
                        local a = entryAngle + t * math.pi * 2.5
                        position = orbitCenter + Vector3.new(math.cos(a), 0, -math.sin(a)) * 6
                    end
                    local travelled = position - lastPosition
                    if travelled.Magnitude > 0.001 then
                        ribbonPart.CFrame = CFrame.lookAt(position, position + travelled)
                    end
                    lastPosition = position
                    if alpha >= 1 then
                        ribbon:Disconnect()
                        timeManager:GetParticles():AbsoluteDisable(travelVFX)
                        task.delay(0.5, function()
                            travelVFX:Destroy()
                        end)
                    end
                end)
                VFXMaid:Add(ribbon)
            end
        },

        {
            Time = 2,
            action = function()
                local swirl = VFXCreationForBasicStuff(Meshes.Barrage, TargetRootPartCFrame * CFrame.new(0, -1.5, 0))
                timeManager:GetParticles():AbsoluteEmit(swirl)
            end
        },

        {
            Time = 2.761,
            action = function()
                unit:PivotTo(returnPoint)
            end
        },

        {
            Time = 2.767,
            action = function()
                local animationTrack = timeManager:PlayAnimation(
                    unit,
                    Animations:FindFirstChild("Skill2 p2"),
                    Enum.AnimationPriority.Action,
                    false
                )
                VFXMaid:GiveTasks(animationTrack)
                local returnVFX = VFXCreationForBasicStuff(Meshes.Return, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(returnVFX)
            end
        }
    }))

    task.wait(2.767)
end

return Skill
