return function(self, buffData)
    local oldHealth = self.GameClass:GetBaseHealth()
    local oldMaxHealth = self.GameClass:GetBaseMaxHealth()
    local bonusHealth = math.floor(oldMaxHealth * (buffData.Value / 100))
    self.GameClass:SetBaseHealth(oldHealth + bonusHealth)
    self.GameClass:SetBaseMaxHealth(oldMaxHealth + bonusHealth)
end
