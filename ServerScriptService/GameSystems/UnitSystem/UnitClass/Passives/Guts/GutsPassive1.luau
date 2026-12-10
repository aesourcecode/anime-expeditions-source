local HTTPServive = game:GetService("HttpService")
local ServerScriptService = game:GetService("ServerScriptService")
local Maid = require("@packages/Maid")
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Each hit of an attack from this unit will apply $Bleed

Every hit from a $RegularAttack from this unit will:
- Deal the remaining total damage of $Bleed instantly as $TrueDamage
- Remove $Bleed
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local hitData = {}

    local function procPassive(enemy: UnitClass.Enemy)
        local totalBleedDamage = 0
        local bleedEffects = {}

        for _, statusEffect in enemy.StatusEffects do
            if statusEffect.EffectName ~= "Bleed" then
                continue
            end
            -- Bleed owned by another unit (e.g. $AlucardPassive2) can't be consumed
            if not statusEffect:CanBeModifiedBy(unit) then
                continue
            end

            local remainingDamage = statusEffect:GetTickDamage() * statusEffect:GetRemainingTicks()
            if remainingDamage <= 0 then
                continue
            end

            totalBleedDamage += remainingDamage
            table.insert(bleedEffects, statusEffect)
        end

        for _, statusEffect in bleedEffects do
            local index = table.find(enemy.StatusEffects, statusEffect)
            if not index then
                continue
            end

            local effect = enemy.StatusEffects[index]
            effect:Destroy()
        end
        table.clear(bleedEffects)

        if totalBleedDamage <= 0 then
            return
        end
        unit:DamageEnemy(enemy, {
            Damage = totalBleedDamage,
            AttackType = "Extra",
            DamageType = "StatusEffect",
            TrueDamage = true,
            SkillName = script.Name
        })
    end

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        local enemy = damageInfo.Enemy
        if not enemy or not next(enemy) or not enemy.Alive then
            return
        end
        if damageInfo.AttackType ~= "Default" then
            return
        end

        local statusEffects = table.clone(damageInfo.StatusEffects or unit:GetStatusEffects() or {})
        statusEffects.Bleed = nil
        damageInfo.StatusEffects = statusEffects

        if not hitData[enemy] then
            hitData[enemy] = 0
            enemy.Maid:Add(function()
                if hitData[enemy] then
                    hitData[enemy] = nil
                end
            end)
        end
        hitData[enemy] += 1

        if hitData[enemy] % 2 ~= 0 then
            unit:ApplyStatusEffect(damageInfo.Enemy, "Bleed", {
                IgnoreCooldown = true,
                CooldownId = HTTPServive:GenerateGUID(false)
            })
        else
            procPassive(enemy)
        end
    end))

    maid:Add(function()
        table.clear(hitData)
    end)
end
