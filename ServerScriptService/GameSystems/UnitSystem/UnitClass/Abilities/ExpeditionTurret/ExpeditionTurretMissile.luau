local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local AbilityUtils = require(ServerScriptService.GameSystems.UnitSystem.AbilityUtils)
local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)

local Ability = {}

--[[
    Select an area where the turret will fire a missile to
]]

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local attackDelays = unit:GetSkillDelays(nil, "ExpeditionTurretMissile")
    local newCFrame = nil
    local hitboxSize = parameters[2] or 10
    local damageMulti = (parameters[1] or 2) / 100
    local originalDuration = cooldown:GetDuration()
    cooldown:SetDuration(999_999)

    if parameters.AutoUsed then
        newCFrame = unit:GetAttribute("PreviousAbilityCFrame")
            or AbilityUtils:FreePlacement({
                Ability = parameters.Ability,
                UnitClass = unit,
                RestrictRange = false,
                HitboxSize = hitboxSize,
                Maid = abilityMaid
            })
        unit:SetAttribute("PreviousAbilityCFrame", newCFrame)
    else
        newCFrame = AbilityUtils:FreePlacement({
            Ability = parameters.Ability,
            UnitClass = unit,
            RestrictRange = false,
            HitboxSize = hitboxSize,
            Maid = abilityMaid
        })
        unit:SetAttribute("PreviousAbilityCFrame", newCFrame)
    end

    if not newCFrame then
        cooldown:Destroy()
        return `Placement Canceled!`
    end

    if not newCFrame and parameters.AutoUsed then
        local gamePlayerClass = unit:GetOwnerGamePlayerClass()
        if not gamePlayerClass then
            return
        end

        local gameUnitId = unit:GetReplicaID()
        gamePlayerClass:ToggleAutoAbility(gameUnitId, script.Name, false)
    end

    local unitCFrame = unit:GetCFrame()
    local _zoneOffset = unitCFrame:PointToObjectSpace(newCFrame.Position)

    cooldown:ResetStartTime()
    cooldown:SetDuration(originalDuration)

    -- Lock target position
    local oldPriority = unit:GetTargetPriority()
    unit:LockTargetPriority()
    unit:SetTargetPriority("None")

    abilityMaid:Add(function()
        if not PassiveUtils:IsValidUnit(unit) then
            return
        end
        unit:UnlockTargetPriority()
        unit:SetTargetPriority(oldPriority)
    end)

    -- Pause attack
    unit:PauseAttackLoop()
    unit:ClearQueuedAttacks()
    unit:StopAttack()

    abilityMaid:Add(function()
        if not PassiveUtils:IsValidUnit(unit) then
            return
        end
        unit:ClearQueuedAttacks()
        unit:ResumeAttackLoop()
    end)

    -- Create attack
    local attackInfo = {
        Damage = (unit:GetDamage() * damageMulti) * attackDelays.Ticks,
        TargetCFrame = newCFrame,

        IgnoreCachedHitbox = true,
        IgnoreTarget = true,

        AttackType = "Ability",
        HitboxType = "Circle",
        HitboxSize = hitboxSize,
        Range = 999_999
    }

    local newAttack = unit:QueueAttack("ExpeditionTurretMissile", attackInfo, -1)
    abilityMaid:Add(function()
        unit:ClearQueuedAttacks()
        unit:StopAttack()
    end)

    -- Cleanup
    newAttack.Maid:Add(function()
        abilityMaid:Destroy()
    end)
end

return Ability
