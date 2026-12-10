return function(self, cardData)
    self:ConnectUnits(function(unit)
        unit:BeforeAbilityCooldownApplied(function(cooldownParams)
            cooldownParams.Duration *= (1 + cardData.Value / 100)
        end)
    end)
end
