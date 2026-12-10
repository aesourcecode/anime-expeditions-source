return function(self, cardData)
    self:ConnectEnemies(function(enemy)
        enemy.SlowImmunity = true
        enemy:UpdateSpeed()
    end)
end
