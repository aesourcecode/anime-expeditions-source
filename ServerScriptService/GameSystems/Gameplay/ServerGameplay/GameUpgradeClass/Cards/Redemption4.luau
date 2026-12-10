local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage.Shared.Information)

return function(self, cardData)
    local resistanceType = Information.Archetypes:GetRandomArchetype()
    self:ConnectEnemies(function(enemy)
        enemy:AddResistance(resistanceType, cardData.Value)
    end)
end
