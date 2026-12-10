local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
For each $HeatStack applied to an enemy, this unit deals:

- {1}% increased damage to that enemy per $HeatStack

When an enemy reaches {2} $HeatStack:

- This unit applies $Fire to that enemy
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local damageMulti = parameters[1] and parameters[1] / 100 or 0.1
    local burnRequirement = parameters[2] or 10

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        local enemy = damageInfo.Enemy
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        local heatStacks = enemy:GetStatusEffectCount("HeatStack")
        if heatStacks <= 0 then
            return
        end

        damageInfo.Damage *= 1 + (heatStacks * damageMulti)
    end))

    maid:Add(unit.StatusEffectApplied:Connect(function(enemy, statusEffect)
        if statusEffect.EffectName ~= "HeatStack" then
            return
        end
        if enemy:GetStatusEffectCount("HeatStack") < burnRequirement then
            return
        end

        unit:ApplyStatusEffect(enemy, "Fire")
    end))
end
