local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)

return function(self, cardInfo: {})
    local damageStatusEffects = Information.StatusEffects:GetStatusEffects({ "Damage" }, Information.Update)

    self:ConnectUnits(function(unit)
        unit.Maid:GiveTask(unit.StatusEffectApplied:Connect(function(enemy, statusEffect, parameters)
            if parameters.IsSpread then
                return
            end
            if math.random(1, 100) > cardInfo.Value then
                return
            end

            local randomEffect = damageStatusEffects[math.random(1, #damageStatusEffects)]
            task.defer(function()
                if enemy and next(enemy) and enemy.Alive then
                    unit:ApplyStatusEffect(enemy, randomEffect, {
                        IgnoreCooldown = true,
                        Damage = statusEffect.Damage,
                        IsSpread = true
                    })
                end
            end)
        end))
    end)
end
