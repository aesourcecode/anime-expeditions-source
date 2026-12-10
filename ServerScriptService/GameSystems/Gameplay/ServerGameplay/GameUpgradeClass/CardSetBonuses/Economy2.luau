local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameUpgradesInfo = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo)

return function(self)
    local config = GameUpgradesInfo:GetBonus(script.Name)

    self.CardMaid:GiveTask(self.GameClass.EnemyKilled:Connect(function(player, enemy)
        if math.random(1, 100) > config.Chance then
            return
        end
        self.GameClass:GivePlayersStatAnvil(self.GameClass:GetPlayers())
    end))
end
