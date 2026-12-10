local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    When a $FollowUpAttack happens in this unit's range (Cooldown: {1}s):
    - $FollowUpAttack at {2}% of this unit's current damage
    - Apply $TrunksPassive1
]]

--[[
    if transformed
    - Increases $TrunksPassive2 $FollowUpAttack damage by {2}%

]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local cooldownDuration = parameters[1] or 8
    local followUpDamageMulti = parameters[2] and parameters[2] / 100 or 1.5
    local pendingFollowUp = nil
    local connections = {}

    local abilityParams = unit:GetAbilityParameters("TrunksAbility1")
    local extraFollowUpMulti = abilityParams[2] and abilityParams[2] / 100 or 1

    local passive1Params = unit:GetPassiveParameters("TrunksPassive1")
    local markDuration = passive1Params[2] or 5

    local function onFollowUp(damageInfo)
        if not damageInfo or not damageInfo.TargetId then
            return
        end

        local currentTime = unit.TimeManager.Time
        local cooldownStartTime = unit:GetAttribute("TrunksPassive2Cooldown")
        if
            cooldownStartTime
            and cooldownStartTime <= currentTime
            and not PassiveUtils:IsTimePassed(unit, cooldownStartTime, cooldownDuration)
        then
            return
        end
        if pendingFollowUp then
            return
        end
        local enemy = unit:GetEnemyFromId(damageInfo.TargetId)
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        local followUpDamage = unit:GetDamage() * followUpDamageMulti
        if unit:IsTransformed() then
            followUpDamage += unit:GetDamage() * extraFollowUpMulti
        end

        local targetId = enemy:GetId()
        unit:ApplyStatusEffect(enemy, "TrunksMark", { Duration = markDuration, Cooldown = 0, CooldownId = "TrunksMark" })

        pendingFollowUp = PassiveUtils:FollowUp(unit, nil, 1, {
            -- Range = 99_999, HitboxSize = 99_999, HitboxType = "Single",
            Damage = followUpDamage,
            TargetId = targetId
        })

        maid:Add(pendingFollowUp.Stopped:Once(function()
            pendingFollowUp = nil
        end))

        maid:Add(pendingFollowUp.Maid)
        unit:SetAttribute("TrunksPassive2Cooldown", currentTime)
    end

    local function trackUnit(otherUnit: UnitClass.Class)
        connections[otherUnit] = otherUnit.AttackStarted:Connect(function(skillName, attackType, damageInfo)
            if attackType ~= "FollowUp" then
                return
            end
            onFollowUp(damageInfo)
        end)
    end

    local function untrackUnit(otherUnit: UnitClass.Class)
        if connections[otherUnit] then
            connections[otherUnit]:Disconnect()
            connections[otherUnit] = nil
        end
    end

    maid:Add(PassiveUtils:ConnectUnitAddedInRange(unit, { IncludePlacedUnits = true }, trackUnit))
    maid:Add(PassiveUtils:ConnectUnitRemovedInRange(unit, nil, untrackUnit))

    maid:Add(function()
        for _, connection in connections do
            connection:Disconnect()
        end
        table.clear(connections)
    end)
end
