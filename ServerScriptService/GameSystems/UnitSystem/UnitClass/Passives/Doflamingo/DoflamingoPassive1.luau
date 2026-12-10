local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Every {1} $RegularAttacks will $DoflamingoCocoon the enemies hit:
    - Enemies are either stunned for {2} hits, or {3} seconds
    If the $DoflamingoCocoon is broken after {2} hits:
    - Deal {4}% of this unit's current damage
    If the $DoflamingoCocoon is not broken before {3} seconds:
    - $DoflamingoCocoon despawns
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    const attacksToActivate = parameters[1] or 3
    const hitsToBreak = parameters[2] or 3
    const stunDuration = parameters[3] or 5

    const explosionDamageMulti = (parameters[4] and parameters[4] / 100) or 0.1
    const _explosionRange = 5

    local hitCount = {}
    local activeCocoons = {}

    local newCounter = unit:GetCounter(script.Name, {
        DisplayName = "Attacks",
        MaxValue = attacksToActivate,
        FillGradient = "Pink",
        Passive = parameters.Passive
    })
    maid:Add(newCounter)

    maid:Add(unit.AttackStarted:Connect(function(attackName, attackType)
        if attackType ~= "Default" then
            return
        end
        newCounter:Add(1)
    end :: UnitClass.AttackListener))

    maid:Add(unit.AttackEnded:Connect(function(attackName, attackType)
        if attackType ~= "Default" then
            return
        end
        if newCounter:GetValue() >= newCounter:GetMaxValue() then
            newCounter:Empty()
        end
    end :: UnitClass.AttackListener))

    maid:Add(PassiveUtils:ConnectAttack(unit, "Default", function(damageInfo, attackCount)
        local enemy: UnitClass.Enemy = damageInfo.Enemy

        if newCounter:GetValue() < newCounter:GetMaxValue() then
            return
        end

        if activeCocoons[enemy] then
            return
        end

        local statusEffect = unit:ApplyStatusEffect(enemy, "Stun", { Duration = stunDuration })
        if not statusEffect then
            return
        end

        -- Add effect
        hitCount[enemy] = 0
        activeCocoons[enemy] = true

        -- Clear table
        statusEffect.Maid:Add(function()
            task.defer(function()
                activeCocoons[enemy] = nil
                hitCount[enemy] = nil
            end)
        end)

        -- Do explosion
        statusEffect.Maid:Add(function()
            if not PassiveUtils:IsEnemyAlive(enemy) then
                return
            end
            if not next(unit) or not unit:IsActive() then
                return
            end
            if (hitCount[enemy] or 0) < hitsToBreak then
                return
            end
            if not unit or not next(unit) then
                return
            end

            local _enemyCFrame = enemy:GetCFrame()
            local damage = unit:GetDamage() * explosionDamageMulti

            local damageParams: Types.DamageInfo = {
                Damage = damage,
                AttackType = "Extra"
            }
            unit:DamageEnemy(enemy, damageParams)
        end)

        -- Handle ticks
        statusEffect.Maid:Add(enemy.Damaged:Connect(function(damageInfo)
            if damageInfo.AttackType ~= "Default" then
                return
            end
            hitCount[enemy] += 1

            if hitCount[enemy] >= hitsToBreak then
                statusEffect:Destroy()
            end
        end))
    end))
end
