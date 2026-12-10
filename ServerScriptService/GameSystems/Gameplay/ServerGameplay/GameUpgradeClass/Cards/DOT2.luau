local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)

return function(self, cardInfo: {})
    local damageStatusEffects = Information.StatusEffects:GetStatusEffects({ "Damage" })
    self:ConnectUnits(function(unit)
        unit.Maid:GiveTask(unit:BeforeStatusEffectApplied(function(params)
            local effectInfo = Information.StatusEffects.Effects[params.EffectName]
            if not effectInfo or not table.find(damageStatusEffects, params.EffectName) then
                return
            end

            local baseDuration = params.Duration or effectInfo.Duration or 1
            local baseTicks = params.Ticks or effectInfo.Ticks or 1
            local tickInterval = baseDuration / baseTicks -- time between each tick, before this card

            local newDuration = baseDuration + cardInfo.Value
            local newTicks = math.floor(newDuration / tickInterval) -- same pacing, more ticks since duration is longer

            params.Duration = newDuration
            params.Ticks = newTicks
        end))
    end)
end
