return function(self, cardData)
    self:ConnectEnemies(function(enemy)
        enemy:AddShield(cardData.Value)
    end)
end
