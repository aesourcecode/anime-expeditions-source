return function(self, cardData)
    self:ConnectEnemies(function(enemy)
        enemy.RewindImmunity = true
    end)
end
