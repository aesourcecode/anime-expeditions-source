local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local AbilityUtils = require(ServerScriptService.GameSystems.UnitSystem.AbilityUtils)
local ByakuyaKit = require(ServerScriptService.GameSystems.UnitSystem.UnitClass.Passives.Byakuya.ByakuyaKit)
local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
On activation:

- Select a spot within this unit's range to $Relocate to
- Immediately $FollowUpAttack with $Byakuya_Skill2, targeting the Fastest enemy,
  inflicting $Stagger for {1} second
]]

local Ability = {}

-- "Fastest" skips enemies at 0 speed, so when everything in range is stopped (Stagger,
-- stun, freeze) fall back to the first enemy in range
local function findTarget(unit: UnitClass.Class): UnitClass.Enemy?
    for _, priority in { "Fastest", "First" } do
        local target = unit:FindTarget(priority)
        if PassiveUtils:IsValidEnemy(target) then
            return target
        end
    end
    return nil
end

-- True once the unit has stopped moving, false if it was destroyed while waiting
local function waitForMoveEnd(unit: UnitClass.Class): boolean
    while next(unit) and unit:IsMoving() do
        task.wait()
    end
    return next(unit) ~= nil
end

-- Auto use has no spot to pick, so it skips the teleport and waits for an enemy to follow
-- up on. It also waits out a relocation: its target is picked now, and the follow-up only
-- starts once he arrives, by when that enemy may be gone or out of range (the auto retry
-- fires it after)
function Ability.CanAutoUse(unit: UnitClass.Class): boolean
    if unit:IsMoving() then
        return false
    end
    return findTarget(unit) ~= nil
end

function Ability.Start(unit: UnitClass.Class, parameters, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    local parameters = parameters or {}
    local staggerDuration = parameters[1] or 1

    if not parameters.AutoUsed then
        -- Held while the spot is picked, so the cooldown starts from the teleport
        local originalCooldown = cooldown:GetDuration()
        cooldown:SetDuration(999_999)

        local targetCFrame = AbilityUtils:UnitPlacement({
            Ability = parameters.Ability,
            UnitClass = unit,
            RestrictRange = true,
            Maid = abilityMaid
        })
        -- A string result refunds the use and removes the cooldown
        if not targetCFrame then
            return "Teleport canceled!"
        end

        -- Teleporting mid-relocation leaves the client's move tween heading to the old
        -- spot
        if not waitForMoveEnd(unit) then
            return
        end

        -- Picking the spot can take a while; abilities may have been disabled or he got
        -- stunned
        if unit:IsAbilitiesDisabled() or unit:IsStunned() then
            return "Unable to teleport right now!"
        end

        unit:StopAttack()
        if not unit:SetCFrame(targetCFrame) then
            return "Unable to teleport to this location!"
        end

        cooldown:ResetStartTime()
        cooldown:SetDuration(originalCooldown)
    end

    local target = findTarget(unit)
    if not target then
        return if parameters.AutoUsed then "No enemies in range!" else nil
    end

    PassiveUtils:QueueSkillFollowUp(unit, {
        SkillName = ByakuyaKit.Skills.PetalExecution,
        Target = target,
        Priority = ByakuyaKit.FollowUpPriority.FlashBlossom,
        StatusEffects = {
            Stagger = {
                Duration = staggerDuration
            }
        },
        Maid = abilityMaid
    })
end

return Ability
