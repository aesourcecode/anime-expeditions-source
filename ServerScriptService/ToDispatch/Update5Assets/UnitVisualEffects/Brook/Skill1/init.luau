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

    local function emitAtRoot(effect: PVInstance)
        SkillVFXUtils:Emit(params, effect, rootPart.CFrame)
    end

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill3, Enum.AnimationPriority.Action, false))

    local events = {
        {
            Time = 0.217,
            action = function()
                emitAtRoot(meshes.Strumming)
            end
        },

        -- Three strikes, 0.2s apart
        {
            Time = 1.983,
            action = function()
                emitAtRoot(meshes.Strikes)
            end
        },
        {
            Time = 2.183,
            action = function()
                emitAtRoot(meshes.Strikes2)
            end
        },
        {
            Time = 2.383,
            action = function()
                emitAtRoot(meshes.Strikes3)
            end
        }
    }

    vfxMaid:Add(Timeline.Play(timeManager, events))
    task.wait(Timeline.GetLength(events))
end

return Skill
