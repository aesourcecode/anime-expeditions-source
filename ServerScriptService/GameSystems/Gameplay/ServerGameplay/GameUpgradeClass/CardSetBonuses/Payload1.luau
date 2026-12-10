local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameUpgradesInfo = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo)

return function(self)
    local config = GameUpgradesInfo:GetBonus(script.Name)

    self.CardMaid:GiveTask(self.GameClass.NodeArrived:Connect(function(nodeType: string)
        if nodeType ~= "Checkpoint" then
            return
        end

        local old = self.GameClass:GetBaseHealth()
        local maxHealth = self.GameClass:GetBaseMaxHealth()
        local newHealth = math.min(old + config.Value, maxHealth)

        self.GameClass:SetBaseHealth(newHealth)
    end))
end
