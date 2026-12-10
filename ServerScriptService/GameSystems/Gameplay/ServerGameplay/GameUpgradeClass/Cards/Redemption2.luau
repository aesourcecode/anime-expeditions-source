return function(self, cardData)
    self:ConnectEnemies(function(enemy)
        enemy:AddDebuff("Speed", -(cardData.Value / 100))
    end)
end
