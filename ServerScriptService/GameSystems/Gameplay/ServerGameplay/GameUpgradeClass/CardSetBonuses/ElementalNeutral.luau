local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameUpgradesInfo = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo)

return function(self)
    local gameClass = self.GameClass
    local config = GameUpgradesInfo:GetBonus(script.Name)
    local totalTakedowns = 0

    self.CardMaid:GiveTask(gameClass.EnemyKilled:Connect(function(player, enemy)
        totalTakedowns += 1
        if totalTakedowns % config.RequiredTakedowns ~= 0 then
            return
        end

        for _, gamePlayer in gameClass.GamePlayers do
            for _, unit in gamePlayer.GameUnits do
                if not unit or not next(unit) then
                    continue
                end

                for _, stat in { "Damage", "CritChance", "CritDamage" } do
                    local buff = unit:ApplyBuff(unit, {
                        Stat = stat,
                        Type = "Multiply",
                        Value = config.StatMulti / 100,
                        Duration = config.EnragedDuration,
                        TimeManager = gameClass.TimeManager,
                        SourceText = "Enraged"
                    })
                    unit.Maid:Add(buff)
                end
            end
        end
    end))
end
