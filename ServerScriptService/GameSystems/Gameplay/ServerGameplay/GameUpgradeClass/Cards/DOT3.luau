local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)

return function(self, cardInfo: {})
    self:ConnectUnits(function(unit)
        -- Replaced with real DoT crit implementation
        -- unit.Maid:GiveTask(unit:BeforeStatusEffectApplied(function(params) if not
        -- Information.StatusEffects:HasTag(params.EffectName, "Damage") then return end
        -- local rolledCrit = math.random() * 100 <= cardInfo.Value if rolledCrit then
        -- params.Damage = (params.Damage or 0) * (1 + (cardInfo.CritDamage or 100) / 100)
        -- params.IsCrit = true end end))

        -- Give CritChance to units that currently have a damage-type DoT active
        local hasDamageEffect = false
        for effectName in unit:GetStatusEffects() do
            if Information.StatusEffects:HasTag(effectName, "Damage") then
                hasDamageEffect = true
                break
            end
        end

        if hasDamageEffect then
            self:ApplyUnitBuff(unit, {
                Stat = "CritChance",
                Value = cardInfo.CritChance,
                Type = "Add",
                StackId = "DoTCrit"
            })
        end
    end)
end
