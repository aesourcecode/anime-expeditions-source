-- Benimaru 2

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

    local function TemporarilyUnanchor(model: Model)
        local originalStates = {}

        for _, descendant in model:GetDescendants() do
            if descendant:IsA("BasePart") then
                originalStates[descendant] = descendant.Anchored
                descendant.Anchored = false
            end
        end

        return function()
            for part, wasAnchored in originalStates do
                if part.Parent then
                    part.Anchored = wasAnchored
                end
            end
        end
    end

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill2, Enum.AnimationPriority.Action3, false)
    local animationTrack2 = broom
            and timeManager:PlayAnimation(broom, Animations.BroomSkill2, Enum.AnimationPriority.Action3, false)
        or nil
    VFXMaid:GiveTasks(animationTrack, animationTrack2)

    local weld1, reanchor

    VFXMaid:Add(Timeline.Play(timeManager, {

        {
            Time = 0.717,
            action = function()
                local barrage = VFXCreationForBasicStuff(Meshes.Barrage, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(barrage)
                if broom then
                    reanchor = TemporarilyUnanchor(broom)
                    local weld1 = Instance.new("WeldConstraint")
                    weld1.Part0 = broom.Sphere
                    weld1.Part1 = rt
                    weld1.Parent = rt
                    VFXMaid:Add(weld1)
                end

                local domeCenter = rt.Position
                local startRotation = unit:GetPivot().Rotation
                local startTime = timeManager.Time
                local lastPosition = domeCenter

                local flail
                flail = RunService.Heartbeat:Connect(function()
                    local elapsed = timeManager.Time - startTime
                    local alpha = math.clamp(elapsed / 1.7, 0, 1)
                    local theta = elapsed * 12 + math.sin(elapsed * 23) * 0.55
                    local height = 4 + math.sin(elapsed * 11) * 2.6 + math.sin(elapsed * 17.3) * 1.2
                    height = math.clamp(height, 0.4, 8)
                    local pullIn = 1 - math.clamp((alpha - 0.75) / 0.25, 0, 1)
                    local position = domeCenter
                        + Vector3.new(math.cos(theta), 0, -math.sin(theta)) * 15 * pullIn
                        + Vector3.new(0, height * pullIn, 0)
                    local travelled = position - lastPosition
                    if travelled.Magnitude > 0.001 then
                        unit:PivotTo(CFrame.lookAt(position, position + travelled))
                    end
                    lastPosition = position
                    if alpha >= 1 then
                        flail:Disconnect()
                        unit:PivotTo(CFrame.new(domeCenter) * startRotation)
                    end
                end)
                VFXMaid:Add(flail)
            end
        },

        {
            Time = 2.550,
            action = function()
                local explode = VFXCreationForBasicStuff(Meshes.Explosion, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(explode)
            end
        }
    }))
    task.wait(2.55 + 0.06)
end

return Skill
