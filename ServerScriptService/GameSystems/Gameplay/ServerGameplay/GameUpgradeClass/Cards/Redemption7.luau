return function(self, cardData)
    self:ConnectEnemies(function(enemy)
        enemy:AddDamageReduction(cardData.Value)
    end)
end
