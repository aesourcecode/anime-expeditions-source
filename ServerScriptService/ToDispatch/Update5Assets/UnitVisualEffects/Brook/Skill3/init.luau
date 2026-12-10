local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))
local Timeline = require(Shared:WaitForChild("Timeline"))

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart

    SkillVFXUtils:PlaySound(params, sounds, rootPart)

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill1, Enum.AnimationPriority.Action, false))

    local events = {
        {
            Time = 0.483,
            action = function()
                SkillVFXUtils:Emit(params, meshes.Part1, rootPart.CFrame)
            end
        },

        {
            Time = 1.2,
            action = function()
                SkillVFXUtils:Emit(params, meshes.Part2, rootPart.CFrame)
            end
        }
    }

    vfxMaid:Add(Timeline.Play(timeManager, events))
    task.wait(Timeline.GetLength(events))
end

return Skill
