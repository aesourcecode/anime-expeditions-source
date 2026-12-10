local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    In Imperfect form:
    - Copy {1}% base damage of the strongest unit in range

    In Semiperfect form:
    - This unit gains $BioGel on attack
    $BioGel will:
    - $Slow enemies by {3}% for {4} seconds
    - $Stun enemies for {5} seconds on expiry

    In Perfect form:
    On $Takedown of an enemy inflicted with $BioGel:
    - Increase this unit's range by {6}% (Capacity: {7}%)
    - Increase this unit's AoE size by {8}% (Capacity: {9}%)
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local damageMulti = parameters[1] and parameters[1] / 100 or 0.1

    local biogelSlow = parameters[3] and parameters[3] / 100 or 0.1
    local biogelDuration = parameters[4] or 5
    local biogelStunDuration = parameters[5] or 3

    local rangePerTakedown = parameters[6] and parameters[6] / 100 or 0.1
    local rangePerTakedownCap = parameters[7] and parameters[7] / 100 or 0.2

    local aoePerTakedown = parameters[8] and parameters[8] / 100 or 0.1
    local aoePerTakedownCap = parameters[9] and parameters[9] / 100 or 0.2

    local ownBuff = nil

    local biogelTakedowns = 0
    local biogelRangeBuff = nil
    local biogelAoEBuff = nil

    local newMaid = Maid.new()
    maid:Add(newMaid)

    local function isBuffActive(buff)
        return buff and next(buff) and buff.GetValue and buff.SetValue
    end

    local function clearBuffReferences()
        ownBuff = nil
        biogelRangeBuff = nil
        biogelAoEBuff = nil
    end

    local stopped = true
    unit:PauseAttackLoop()

    local function updateImperfectBuffs()
        local newBuffValue = nil
        local strongest = nil

        PassiveUtils:CallOnUnitsInRange(unit, nil, function(otherUnit)
            if otherUnit.ID == unit.ID then
                return
            end

            local damage = math.round(otherUnit:GetBaseStat("Damage") * damageMulti)
            if not newBuffValue or damage > newBuffValue then
                newBuffValue = damage
                strongest = otherUnit
            end
        end)

        if not newBuffValue then
            newMaid.DamageOverride = nil
            unit:PauseAttackLoop()
            stopped = true
            return
        end

        -- Self buff (named key replaces prior override cleanup)
        newMaid.DamageOverride = nil
        newMaid.DamageOverride = unit:SetOverridedBaseStats({ Damage = newBuffValue })

        if stopped then
            unit:ResumeAttackLoop()
            stopped = false
        end

        return strongest
    end

    local function updatePerfectBuff()
        -- Range buff
        local biogelRangeValue = math.min(rangePerTakedown * biogelTakedowns, rangePerTakedownCap)
        if not isBuffActive(biogelRangeBuff) then
            biogelRangeBuff = unit:ApplyBuff(unit, {
                Stat = "Range",
                Type = "Multiply",
                Value = biogelRangeValue,
                SourceText = "$" .. script.Name
            })
            newMaid.BioGelRangeBuff = biogelRangeBuff
        elseif biogelRangeBuff:GetValue() ~= biogelRangeValue then
            biogelRangeBuff:SetValue(biogelRangeValue)
        end

        -- AoE buff
        local biogelAoEValue = math.min(aoePerTakedown * biogelTakedowns, aoePerTakedownCap)
        if not isBuffActive(biogelAoEBuff) then
            biogelAoEBuff = unit:ApplyBuff(unit, {
                Stat = "HitboxSize",
                Type = "Multiply",
                Value = biogelAoEValue,
                SourceText = "$" .. script.Name
            })
            newMaid.BioGelAoEBuff = biogelAoEBuff
        elseif biogelAoEBuff:GetValue() ~= biogelAoEValue then
            biogelAoEBuff:SetValue(biogelAoEValue)
        end
    end

    local function startPassive()
        -- Imporfect stuff
        local trackedUpgradeUnits = {}

        local function ensureUpgradeListener(otherUnit)
            if trackedUpgradeUnits[otherUnit] then
                return
            end
            trackedUpgradeUnits[otherUnit] = true

            local unitId = otherUnit.ID
            local upgradedKey = unitId .. "Upgraded"
            local destroyingKey = unitId .. "Destroying"

            newMaid[upgradedKey] = otherUnit.Upgraded:Connect(function()
                updateImperfectBuffs()
            end)

            newMaid[destroyingKey] = otherUnit.Destroying:Connect(function()
                trackedUpgradeUnits[otherUnit] = nil
                newMaid[upgradedKey] = nil
                newMaid[destroyingKey] = nil
            end)
        end

        local function onRangeEntered(otherUnit)
            newMaid:Add(task.defer(function()
                ensureUpgradeListener(otherUnit)
                updateImperfectBuffs()
            end))
        end

        local function onRangeLeft(otherUnit)
            newMaid:Add(task.defer(function()
                updateImperfectBuffs()
            end))
        end

        PassiveUtils:ConnectUnitAddedInRange(unit, { IncludePlacedUnits = true }, function(otherUnit)
            onRangeEntered(otherUnit)
        end)

        PassiveUtils:ConnectUnitRemovedInRange(unit, nil, function(otherUnit)
            onRangeLeft(otherUnit)
        end)

        -- Semi perfect stuff
        newMaid:Add(unit:BeforeDamageDealt(function(damageInfo)
            if not unit.SemiPerfect and not unit.Perfect then
                return
            end

            local enemy = damageInfo.Enemy
            if not PassiveUtils:IsValidEnemy(enemy) then
                return
            end

            local newEffect =
                unit:ApplyStatusEffect(enemy, "BioGel", { SpeedScaling = biogelSlow, Duration = biogelDuration })
            if not newEffect or not next(newEffect) then
                return
            end

            local endedKey = enemy:GetId() .. "BioGelEnded"
            newMaid[endedKey] = newEffect.Ended:Once(function()
                newMaid[endedKey] = nil
                if not PassiveUtils:IsValidEnemy(enemy) then
                    return
                end
                unit:ApplyStatusEffect(enemy, "Stun", { Duration = biogelStunDuration })
            end)
        end))

        -- Perfect stuff
        newMaid:Add(unit.GameClass.EnemyAdded:Connect(function(enemy)
            if not unit.Perfect then
                return
            end

            if not PassiveUtils:IsValidEnemy(enemy) then
                return
            end

            local diedKey = enemy:GetId() .. "Died"
            newMaid[diedKey] = enemy.Died:Once(function()
                newMaid[diedKey] = nil
                if enemy:HasStatusEffect("BioGel") then
                    biogelTakedowns += 1
                    updatePerfectBuff()
                end
            end)
        end))
    end

    startPassive()
    maid:Add(unit:GetSignal("AbilityTransformationReset"):Connect(function()
        newMaid:Destroy()
        clearBuffReferences()

        unit:PauseAttackLoop()
        stopped = true

        startPassive()
    end))
end
