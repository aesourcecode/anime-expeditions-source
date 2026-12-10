local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local meshes = script:WaitForChild("Meshes")
local sounds = script:FindFirstChild("Sounds")
local animations = script:WaitForChild("Animations")

local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))

-- // Tuning, in seconds at 1x game speed
local FX_AT = 2.1 -- release burst (Fxs.Fx)
-- The swords' effect (Fxs.SwordFxs). The server hides his held sword at this moment too
-- (SWORD_RELEASE_AT in Abilities/Byakuya/ByakuyaAbility1), so keep the two in sync
local SWORD_FX_AT = 3.0
local DEFAULT_DURATION = 6.5 -- only used if the server didn't send the cast duration

local BODY_PRIORITY = Enum.AnimationPriority.Action3
local SWORDS_PRIORITY = Enum.AnimationPriority.Action3

local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local particles = timeManager:GetParticles()
    local vfxMaid = params.VFXMaid
    local duration = params.Duration or DEFAULT_DURATION

    SkillVFXUtils:PlaySound(params, sounds, unit.HumanoidRootPart)

    -- His placed spot, not his root: he may be mid-teleport from an attack when this
    -- starts
    local origin = params.UnitCFrame

    local swords = SkillVFXUtils:Spawn(params, meshes.Swords, origin)
    local effects = nil

    -- Follow him if Flash Blossom relocates him mid-cast
    local replica = params.Replica
    if replica then
        vfxMaid:GiveTask(replica:OnSet({ "CFrame" }, function(newCFrame: CFrame)
            swords:PivotTo(newCFrame)
            if effects then
                effects:PivotTo(newCFrame)
            end
        end))
    end

    local tracks = timeManager:PlayAnimationsSynced({
        { Model = unit, Animation = animations.Skill1, Priority = BODY_PRIORITY, Looped = false },
        { Model = swords.Ability1, Animation = animations.Skill1Swords, Priority = SWORDS_PRIORITY, Looped = false }
    })
    vfxMaid:GiveTasks(table.unpack(tracks))

    task.wait(FX_AT)
    effects = SkillVFXUtils:Spawn(params, meshes.Fxs, swords:GetPivot())
    particles:AbsoluteEmit(effects.Fx)

    task.wait(math.max(SWORD_FX_AT - FX_AT, 0))
    particles:AbsoluteEmit(effects.SwordFxs)

    task.wait(math.max(duration - SWORD_FX_AT, 0))
    -- The swords go with the animation; the effects get the usual short tail before
    -- cleanup
    swords:Destroy()
end

return Skill
