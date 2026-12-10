local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local AbilityUtils = require(ServerScriptService.GameSystems.UnitSystem.AbilityUtils)
local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local Maid = require("@packages/Maid")
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Select a point within Blood's range at which $ChosoAbility1 will fire at for {4} seconds.

    If an enemy is in $ChosoAbility1:
    - Enemies will take {2}% of Blood's damage every {3} seconds
    - Enemies will be inflicted with $ChosoMark
    - During $ChosoAbility1 Blood will not attack except for this ability. ({1}s CD).
]]

local Ability = {}

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local damageMulti = parameters[1] and parameters[1] / 100 or 0.1
    local attackDelays = unit:GetSkillDelays(nil, "PiercingBlood")

    local newCFrame = nil
    local originalDuration = cooldown:GetDuration()
    cooldown:SetDuration(999_999)

    if parameters.AutoUsed then
        newCFrame = unit:GetAttribute("PreviousAbilityCFrame")
            or AbilityUtils:PathPlacement({
                Ability = parameters.Ability,
                UnitClass = unit,
                RestrictRange = true,
                Maid = abilityMaid
            })
        unit:SetAttribute("PreviousAbilityCFrame", newCFrame)
    else
        newCFrame = AbilityUtils:PathPlacement({
            Ability = parameters.Ability,
            UnitClass = unit,
            RestrictRange = true,
            Maid = abilityMaid
        })
        unit:SetAttribute("PreviousAbilityCFrame", newCFrame)
    end

    if not newCFrame and parameters.AutoUsed then
        local gamePlayerClass = unit:GetOwnerGamePlayerClass()
        if not gamePlayerClass then
            return
        end

        local gameUnitId = unit:GetReplicaID()
        gamePlayerClass:ToggleAutoAbility(gameUnitId, script.Name, false)
    end

    if not newCFrame then
        cooldown:Destroy()
        return `Placement Canceled!`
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
        AttackType = "Ability"
    }

    local _newAttack = unit:QueueAttack("PiercingBlood", attackInfo, -1)
    abilityMaid:Add(function()
        unit:ClearQueuedAttacks()
        unit:StopAttack()
    end)

    -- Duration
    abilityMaid:Add(task.spawn(function()
        unit.TimeManager:wait(attackDelays.TotalTime)
        abilityMaid:Destroy()
    end))
end

return Ability
