local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameUpgradesInfo = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo)

return function(self)
    local gameClass = self.GameClass
    local config = GameUpgradesInfo:GetBonus(script.Name)

    self.CardMaid:GiveTask(task.spawn(function()
        while gameClass and next(gameClass) and gameClass:IsActive() do
            gameClass.TimeManager:Wait(config.Interval)
            if not gameClass or not next(gameClass) then
                break
            end

            local payload = gameClass.MapClass:GetPayload()
            if not payload or gameClass.TimeManager.Paused then
                continue
            end

            local cf = payload and payload.PrimaryPart.CFrame * CFrame.new(0, 1, 0)
            gameClass.Replica:FireAllClients("ElementalLight", cf)

            for _, gamePlayer in gameClass.GamePlayers do
                for _, unit in gamePlayer.GameUnits do
                    if not unit or not next(unit) then
                        continue
                    end
                    local buff = unit:ApplyBuff(unit, {
                        Stat = "Damage",
                        Value = config.DamageMulti / 100,
                        Type = "Multiply",
                        Duration = config.Duration,
                        TimeManager = gameClass.TimeManager,
                        SourceText = "Light Blessing"
                    })
                    unit.Maid:Add(buff)
                end
            end
        end
    end))
end
