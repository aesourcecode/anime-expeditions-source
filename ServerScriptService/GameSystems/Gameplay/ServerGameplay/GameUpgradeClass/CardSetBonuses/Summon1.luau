local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameUpgradesInfo = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo)

return function(self)
    local config = GameUpgradesInfo:GetBonus(script.Name)

    local thread = task.spawn(function()
        while self.GameClass:IsActive() do
            self.GameClass.TimeManager:Wait(config.SummonInterval)

            local pathIndex = self.GameClass.MapClass:GetRandomPath(true)
            if not pathIndex then
                continue
            end

            self.GameClass:SpawnSummon({
                ModelName = config.SummonModelName,
                Name = config.SummonName,
                Health = 1_000,
                PathIndex = pathIndex,
                WaypointIndex = 1,
                PathProgress = 0
            })
        end
    end)
    self.CardMaid:GiveTask(thread)
end
