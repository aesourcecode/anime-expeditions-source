local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sounds = script:WaitForChild("Sounds")

-- Custom modules/functions
local Types = require(Shared:WaitForChild("Types"))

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

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(unit.HumanoidRootPart, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    local weapons = unit:FindFirstChild("Weapons")
    if weapons then
        for i, v in weapons:GetDescendants() do
            if not v:IsA("BasePart") then
                continue
            end
            v.Transparency = 1
        end
    end
end

return Skill
