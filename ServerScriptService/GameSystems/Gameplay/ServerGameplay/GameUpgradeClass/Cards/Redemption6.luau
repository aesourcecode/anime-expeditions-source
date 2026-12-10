return function(self, cardData)
    self:ConnectEnemies(function(enemy)
        enemy:AddRegen(cardData.Value)
    end)
end
