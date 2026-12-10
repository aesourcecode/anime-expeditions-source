local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))
local Timeline = require(Shared:WaitForChild("Timeline"))

local GHOST_OFFSET = CFrame.new(0, 3.5, 8) -- from her root, where the ghost appears
local FLIGHT_TIME = 0.5
local ARC_HEIGHT = 4
local FALLBACK_OFFSET_Y = -1.5 -- below the target's point, if no ground is found under it
local FLAT = Vector3.new(1, 0, 1)
local GHOST_ROTATION = CFrame.Angles(0, math.rad(90), 0) -- how the ghost mesh sits on its pivot

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local particles = timeManager:GetParticles()
    local targetPosition = params.TargetCFrame.Position
    local vfxMaid = params.VFXMaid

    local rootPart = unit.HumanoidRootPart :: BasePart

    SkillVFXUtils:PlaySound(params, sounds, rootPart)

    vfxMaid:GiveTasks(timeManager:PlayAnimation(unit, animations.Skill3, Enum.AnimationPriority.Action, false))

    local ghost

    local events = {
        {
            Time = 0,
            action = function()
                SkillVFXUtils:Emit(params, meshes.SpawnFX, rootPart.CFrame * GHOST_OFFSET)
            end
        },

        {
            Time = 0.3,
            action = function()
                ghost = SkillVFXUtils:Spawn(params, meshes.Ghost, rootPart.CFrame * GHOST_OFFSET * GHOST_ROTATION)
                particles:AbsoluteEnable(ghost)
                particles:AbsoluteEmit(ghost)
            end
        },

        -- Arcs onto the target and bursts
        {
            Time = 0.683,
            action = function()
                local startPosition = ghost:GetPivot().Position
                local fallback = targetPosition + Vector3.new(0, FALLBACK_OFFSET_Y, 0)
                local landing = SkillVFXUtils:GetGroundBelow(params, unit, fallback) or fallback
                local apex = startPosition:Lerp(landing, 0.5) + Vector3.new(0, ARC_HEIGHT, 0)

                -- On top of the target it has no heading, so it takes hers
                local heading = (landing - startPosition) * FLAT
                if heading.Magnitude < 0.001 then
                    heading = rootPart.CFrame.LookVector * FLAT
                end

                SkillVFXUtils:Animate(params, FLIGHT_TIME, function(alpha)
                    local position, tangent = SkillVFXUtils:QuadraticBezier(alpha, startPosition, apex, landing)
                    local pitch = math.atan2(tangent.Y, (tangent * FLAT).Magnitude)
                    ghost:PivotTo(
                        CFrame.lookAt(position, position + heading) * CFrame.Angles(pitch, 0, 0) * GHOST_ROTATION
                    )
                    if alpha < 1 then
                        return
                    end

                    SkillVFXUtils:Emit(params, meshes.Explosion, CFrame.new(landing))
                    ghost:Destroy()
                end)
            end
        }
    }

    vfxMaid:Add(Timeline.Play(timeManager, events))
    task.wait(Timeline.GetLength(events))
end

return Skill
