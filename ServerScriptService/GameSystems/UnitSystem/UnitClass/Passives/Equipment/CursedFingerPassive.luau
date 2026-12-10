local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Increase Bleed DOT Damage by {1}% per Bleed stack applied to an enemy. (Capacity: {2}%)
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local effectName = "Bleed"
    local multiplier = parameters[1] and parameters[1] / 100 or 0.1
    local multiplierCapacity = parameters[2] and parameters[2] / 100 or 0.5

    maid:Add(unit.StatusEffectApplied:Connect(function(enemy, statusEffect)
        if statusEffect.EffectName ~= effectName then
            return
        end
        local baseDamage = statusEffect.Damage

        local function UpdateDamage()
            if not PassiveUtils:IsValidEnemy(enemy) then
                return
            end
            local stacks = enemy:GetStatusEffectCount(effectName)
            local currentMultiplier = math.min(stacks * multiplier, multiplierCapacity)
            statusEffect.Damage = baseDamage * (1 + currentMultiplier)
        end
        UpdateDamage()

        statusEffect.Maid:Add(enemy.StatusEffectAdded:Connect(function(addedEffectName)
            if addedEffectName ~= effectName then
                return
            end
            UpdateDamage()
        end))

        statusEffect.Maid:Add(enemy.StatusEffectRemoved:Connect(function(removedEffectName)
            if removedEffectName ~= effectName then
                return
            end
            UpdateDamage()
        end))
    end))
end
