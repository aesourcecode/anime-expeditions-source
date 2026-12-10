-- Griffith 3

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

    local ground = nil
    local lightSword = nil

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill3, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local sound = timeManager:PlaySound(rt, sound, true)
        VFXMaid:Add(sound)
    end

    VFXMaid:Add(Timeline.Play(timeManager, {

        {
            Time = 0.00,
            action = function()
                ground = VFXCreationForBasicStuff(Meshes.Ground, rt.CFrame + Vector3.new(0, -1.5, 0))
                timeManager:GetParticles():AbsoluteEmit(ground)
            end
        },

        {
            Time = 2.400,
            action = function()
                lightSword = VFXCreationForBasicStuff(Meshes.LightSword, rt.CFrame)
                local weld1 = Instance.new("WeldConstraint")
                weld1.Part0 = rightArm
                weld1.Part1 = lightSword:FindFirstChild("Bottom")
                weld1.Parent = lightSword:FindFirstChild("Bottom")
                VFXMaid:Add(weld1)
                timeManager:GetParticles():AbsoluteEmit(lightSword)
            end
        },

        {
            Time = 4.800,
            action = function()
                local slashes = VFXCreationForBasicStuff(Meshes.Slashes, rt.CFrame + Vector3.new(0, -1.5, 0))
                timeManager:GetParticles():AbsoluteEmit(slashes)

                if ground and ground.Parent then
                    timeManager:GetParticles():Disable(ground)
                end

                if lightSword and lightSword.Parent then
                    timeManager:GetParticles():Disable(lightSword)
                end
            end
        }
    }))
    task.wait(4.8)
end

return Skill
