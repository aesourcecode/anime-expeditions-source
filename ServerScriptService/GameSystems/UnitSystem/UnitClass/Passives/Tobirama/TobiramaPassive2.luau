local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
This unit and its $ShadowClones always perform a $FollowUpAttack after attacking.

$FollowUpAttacks from this unit and its $ShadowClones will:

- Deal {1}% of this unit's current damage
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local followUpDamage = parameters[1] and parameters[1] / 100 or 1

    local gameClass = unit.GameClass
    if not gameClass then
        return
    end

    local trackedAttackers = {}
    local pendingFollowUps = {}

    local function isShadowClone(sourceUnit: UnitClass.Class): boolean
        if not PassiveUtils:IsValidUnit(sourceUnit) then
            return false
        end
        if not sourceUnit:IsClone() then
            return false
        end

        return sourceUnit.TobiramaShadowCloneOwner == unit
    end

    local function queueFollowUp(sourceUnit: UnitClass.Class, enemy)
        if pendingFollowUps[sourceUnit] then
            return
        end
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        local queuedAttack = PassiveUtils:FollowUp(sourceUnit, nil, -1, {
            Damage = sourceUnit:GetDamage() * followUpDamage,
            TargetId = enemy:GetId(),
            -- Clones stop their attack loop after their last attack, so a retarget would
            -- never resolve
            StrictTarget = isShadowClone(sourceUnit)
        })

        pendingFollowUps[sourceUnit] = queuedAttack
        if isShadowClone(sourceUnit) then
            sourceUnit.TobiramaShadowCloneFollowUp = queuedAttack
        end

        queuedAttack.Stopped:Once(function()
            pendingFollowUps[sourceUnit] = nil

            if isShadowClone(sourceUnit) then
                sourceUnit.TobiramaShadowCloneFollowUp = nil

                if sourceUnit.TobiramaShadowCloneExpired then
                    sourceUnit:Destroy()
                end
            end
        end)

        sourceUnit.Maid:Add(queuedAttack.Maid)
    end

    local function trackAttacker(sourceUnit: UnitClass.Class)
        if trackedAttackers[sourceUnit] then
            return
        end
        if not PassiveUtils:IsValidUnit(sourceUnit) then
            return
        end
        if sourceUnit ~= unit and not isShadowClone(sourceUnit) then
            return
        end

        local attackMaid = Maid.new()
        trackedAttackers[sourceUnit] = attackMaid
        maid:Add(attackMaid)

        attackMaid:Add(sourceUnit:BeforeAttackStarted(function(attackParams)
            if attackParams.AttackType ~= "FollowUp" then
                return
            end

            attackParams.Damage = sourceUnit:GetDamage() * followUpDamage
        end))

        attackMaid:Add(PassiveUtils:ConnectAttack(sourceUnit, "Default", function(damageInfo)
            queueFollowUp(sourceUnit, damageInfo.Enemy)
        end))

        attackMaid:Add(sourceUnit.Destroying:Once(function()
            trackedAttackers[sourceUnit] = nil
            pendingFollowUps[sourceUnit] = nil
        end))
    end

    trackAttacker(unit)

    for _, clone in unit.Clones do
        trackAttacker(clone)
    end

    maid:Add((unit:GetSignal("TobiramaShadowCloneAdded") :: UnitClass.Signal<UnitClass.Class>):Connect(trackAttacker))

    maid:Add(gameClass.UnitAdded:Connect(function(otherUnit)
        trackAttacker(otherUnit)
    end))

    maid:Add(function()
        table.clear(trackedAttackers)
        table.clear(pendingFollowUps)
    end)
end
