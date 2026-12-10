return function(self, cardData)
    self:ConnectEnemies(function(enemy)
        local bonus = enemy:GetBaseHealth() * (cardData.Value / 100)
        enemy:SetMaxHealthScaled(enemy:GetMaxHealth() + bonus)
    end)
end
