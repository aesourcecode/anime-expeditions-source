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

            local payloadPos = payload.PrimaryPart.CFrame.Position

            for _, enemy in gameClass.Enemies do
                if not enemy or not next(enemy) or not enemy.Alive then
                    continue
                end
                local enemyCFrame = enemy:GetCFrame()
                if not enemyCFrame then
                    continue
                end
                if (enemyCFrame.Position - payloadPos).Magnitude > config.Radius then
                    continue
                end

                enemy:TakeDamage(config.Damage, {
                    Source = "Game",
                    AttackType = "Extra"
                })
            end
        end
    end))
end
