local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Every {1} $RegularAttack:
- $FollowUp with a copy of an attack of the closest unit in range

The $FollowUpAttack will deal:
- {2}% of this unit's current damage, plus {3}% of the closest unit's current damage

On New Attack:
- $FollowUpAttack percentage of closest unit is increased by {4}%
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local _attackCount = 0
    local cooldown = 15

    local attackToActivate = parameters[1] or 5
    local ownerDamageMultiplier = parameters[2] and parameters[2] / 100 or 1
    local allyDamageMultiplier = parameters[3] and parameters[3] / 100 or 1
    local allyDamageMultiplierIncrease = parameters[4] and parameters[4] / 100 or 0.1

    local function getClosestUnit()
        local unitsInRange = PassiveUtils:GetUnitsInRange(unit)

        PassiveUtils:FilterUnits(unitsInRange, function(otherUnit)
            if otherUnit:IsSupport() then
                return false
            end
            if otherUnit:IsClone() then
                return false
            end

            local startTime = otherUnit:GetAttribute("YutaPassive2Cooldown") or 0
            if unit.MatchTimeManager.Time - startTime < cooldown then
                return false
            end
        end)

        PassiveUtils:SortUnits(unitsInRange, function(a, b)
            local magA = GeneralUtils:GetMagnitude(unit:GetCFrame(), a:GetCFrame())
            local magB = GeneralUtils:GetMagnitude(unit:GetCFrame(), b:GetCFrame())
            return magA < magB
        end)

        return unitsInRange[1]
    end

    -- Track new attack
    maid:Add(unit.Upgraded:Connect(function()
        local newAttackName = unit:GetCurrentSkill()

        if newAttackName == "Skill4" then
            allyDamageMultiplier = (allyDamageMultiplierIncrease * 4)
        elseif newAttackName == "Skill3" then
            allyDamageMultiplier = (allyDamageMultiplierIncrease * 3)
        elseif newAttackName == "Skill2" then
            allyDamageMultiplier = (allyDamageMultiplierIncrease * 2)
        else
            allyDamageMultiplier = (allyDamageMultiplierIncrease * 1)
        end
    end))

    -- Counter
    local newCounter = unit:GetCounter(script.Name, {
        DisplayName = "Attacks",
        MaxValue = attackToActivate,
        FillGradient = "Purple",
        Passive = parameters.Passive
    })
    maid:Add(newCounter)

    maid:Add(unit.AttackEnded:Connect(function(attackName, attackType, attackInfo)
        if attackType ~= "Default" then
            return
        end
        newCounter:Add(1)

        if newCounter:GetValue() >= newCounter:GetMaxValue() then
            local closestUnit = getClosestUnit()
            if not closestUnit then
                return
            end

            closestUnit:SetAttribute("YutaPassive2Cooldown", unit.MatchTimeManager.Time)
            newCounter:Empty()

            local randomUnitName = closestUnit:GetUnitName()
            local randomUnitStats = closestUnit:GetUpgradeStats()

            local overwrite = unit:SetOverridedStats({
                HitboxType = randomUnitStats.HitboxType,
                HitboxSize = randomUnitStats.HitboxSize
            })

            local damage = (unit:GetDamage() * ownerDamageMultiplier)
                + (closestUnit:GetStat("Damage") * allyDamageMultiplier)
            local followup = PassiveUtils:FollowUp(unit, randomUnitStats.SkillName, -1, {
                Damage = damage,
                VFXName = randomUnitName,
                HitboxType = randomUnitStats.HitboxType,
                HitboxSize = randomUnitStats.HitboxSize
            })

            local connection = followup.Stopped:Once(function()
                if overwrite then
                    overwrite()
                    overwrite = nil
                end
            end)
        end
    end))
end
