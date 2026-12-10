local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local AbilityUtils = require(ServerScriptService.GameSystems.UnitSystem.AbilityUtils)
local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)

--[[
    Select a unit within this unit's range. On activation:
    - This unit pins that unit to the ground and performs $IchigoVasto_Skill2 aimed at the unit
    - Stuns that unit for {1} seconds
    - All enemies in range of the attack are hit for {2}% damage
]]

local SKILL_NAME = "Skill2"

local Ability = {}

-- Any player's real unit can be pinned, except this unit itself
local function isBlacklisted(unit: UnitClass.Class, otherUnit: UnitClass.Class): boolean
    if otherUnit.ID == unit.ID then
        return true
    end
    if otherUnit:IsClone() then
        return true
    end
    return false
end

local function getSelectionBlacklist(unit: UnitClass.Class): { [number]: string }
    local list = {}
    local gameClass = unit.GameClass
    if not gameClass then
        return list
    end

    for otherUnitId, otherUnit: UnitClass.Class in gameClass:GetGamePlayerUnits() do
        if not isBlacklisted(unit, otherUnit) then
            continue
        end
        table.insert(list, otherUnitId)
    end
    return list
end

local function getClosestUnitInRange(unit: UnitClass.Class): UnitClass.Class?
    local unitPosition = unit:GetCFrame().Position
    local closestUnit = nil
    local closestDistance = math.huge

    for _, otherUnit in unit:GetUnitsInRange() do
        if isBlacklisted(unit, otherUnit) then
            continue
        end
        -- Pinning a unit that can't be stunned wastes the cooldown
        if otherUnit:IsStunned() or otherUnit:IsStunImmune() then
            continue
        end

        local distance = (otherUnit:GetCFrame().Position - unitPosition).Magnitude
        if distance < closestDistance then
            closestDistance = distance
            closestUnit = otherUnit
        end
    end
    return closestUnit
end

-- Auto also waits for an enemy the strike can hit, so it doesn't stun an ally for nothing
function Ability.CanAutoUse(unit: UnitClass.Class): boolean
    if unit:IsAttackLoopPaused() then
        return false
    end
    if #unit:GetEnemiesInRange() == 0 then
        return false
    end
    return getClosestUnitInRange(unit) ~= nil
end

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    -- The strike rides the attack loop, which is paused while busy (e.g. Passive3's grab)
    if unit:IsAttackLoopPaused() then
        return "Unit is busy!"
    end

    local stunDuration = parameters[1] or 3
    local damageMulti = parameters[2] and parameters[2] / 100 or 1

    local targetUnit: UnitClass.Class? = nil

    if parameters.AutoUsed then
        targetUnit = getClosestUnitInRange(unit)
    else
        -- Hold the cooldown while the player picks, then restart it from the actual use
        local originalDuration = cooldown:GetDuration()
        cooldown:SetDuration(999_999)

        targetUnit = AbilityUtils:UnitSelection({
            Ability = parameters.Ability,
            UnitClass = unit,
            RestrictRange = true,
            SelectionBlacklist = getSelectionBlacklist(unit),
            Maid = abilityMaid
        })

        -- The cooldown may have been destroyed mid selection (e.g. on GameStarted)
        if next(cooldown) then
            cooldown:ResetStartTime()
            cooldown:SetDuration(originalDuration)
        end

        -- A grab may have started while the player was picking
        if unit:IsAttackLoopPaused() then
            return "Unit is busy!"
        end
    end

    if not targetUnit then
        return "No unit selected!"
    end
    if not next(targetUnit) or targetUnit.IsDestroying then
        return "No unit selected!"
    end

    -- Queued, not interrupting: cutting the current attack would also cut Passive1's
    -- strike or Passive2's burst. Priority -1 runs it as soon as the current attack ends
    local strike = PassiveUtils:FollowUpNow(unit, SKILL_NAME, -1, {
        SkillName = SKILL_NAME,
        Damage = unit:GetDamage() * damageMulti,

        -- Aimed at the pinned unit, no enemy target needed. TargetCFrame only aims the
        -- VFX: the Full hitbox centres on this unit, so every enemy in this unit's range
        -- is hit
        IgnoreTarget = true,
        TargetCFrame = targetUnit:GetCFrame(),
        HitboxType = "Full"
    })
    abilityMaid:Add(strike.Maid)

    -- Pin once the attack actually begins, so a cancelled strike never stuns the unit
    abilityMaid:Add(strike.Started:Once(function(): ()
        -- A stun mid-swing would cancel the strike before it lands (e.g. Traitor
        -- (Illusion) reflecting the pin back), so stuns on this unit are vetoed until it
        -- ends. A veto rather than MakeStunImmune, which doesn't nest with Passive2's own
        -- immunity window
        strike.Maid:Add(unit:BeforeStunApplied(function(stunData)
            stunData.Duration = 0
        end))

        if not next(targetUnit) or targetUnit.IsDestroying then
            return
        end

        targetUnit:Stun({
            Duration = stunDuration,
            Source = unit.ID
        })

        return
    end))
end

return Ability
