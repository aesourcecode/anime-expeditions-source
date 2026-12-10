return function(self, cardInfo: {})
    local health = self.GameClass:GetBaseHealth()
    local maxHealth = self.GameClass:GetBaseMaxHealth()
    self.GameClass:SetBaseHealth(health + cardInfo.Value)
    self.GameClass:SetBaseMaxHealth(maxHealth + cardInfo.Value)

    for _, gamePlayer in self.GameClass.GamePlayers do
        gamePlayer:AddYen(cardInfo.YenGain or 0)
    end
end
