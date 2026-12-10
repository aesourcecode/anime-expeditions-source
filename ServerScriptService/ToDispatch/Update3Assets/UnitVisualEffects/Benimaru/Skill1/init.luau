-- Benimaru 1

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
    local rArm = unit:FindFirstChild("Right Arm")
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

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    local animationTrack2 =
        timeManager:PlayAnimation(broom, Animations.BroomSkill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack, animationTrack2)

    VFXMaid:Add(Timeline.Play(timeManager, {

        {
            Time = 0.133,
            action = function()
                local charge = VFXCreationForBasicStuff(Meshes.RightArmCharge, rt.CFrame)
                local weld1 = Instance.new("WeldConstraint")
                weld1.Part0 = rArm
                weld1.Part1 = charge:FindFirstChild("RightArmFlame")
                weld1.Parent = charge:FindFirstChild("RightArmFlame")
                VFXMaid:Add(weld1)
                timeManager:GetParticles():AbsoluteEmit(charge)
            end
        },

        {
            Time = 0.383,
            action = function()
                local slash = VFXCreationForBasicStuff(Meshes.SlashesFlame, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(slash)
            end
        }
    }))
    task.wait(0.383 + 0.06)
end

return Skill
