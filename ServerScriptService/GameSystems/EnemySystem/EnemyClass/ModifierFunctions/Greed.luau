local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Information = require(Shared:WaitForChild("Information"))
local MaidClass = require("@packages/Maid")
local TagInfo = Information.EnemyModifiers.List.Greed

local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

-- Every Interval seconds, steals HealthStealPercent of nearby enemies' health into its
-- own health and max health.
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    modifier:OnInterval(TagInfo.Interval, function()
        local enemiesInRange = enemy:GetEnemiesInRange(TagInfo.Radius)

        local stolenHealth = 0
        for _, otherEnemy in enemiesInRange do
            if not enemy or not next(enemy) or not enemy.Alive then
                break
            end
            if otherEnemy == enemy then
                continue
            end
            if not otherEnemy or not next(otherEnemy) then
                continue
            end

            local enemyHealth = otherEnemy:GetHealth()
            if enemyHealth <= 1 then
                continue
            end

            local stolen = enemyHealth * (TagInfo.HealthStealPercent / 100)
            stolenHealth += stolen
            otherEnemy:SetHealth(math.max(1, enemyHealth - stolen))
        end
        stolenHealth = math.floor(stolenHealth)

        if stolenHealth > 0 then
            enemy:SetHealth(enemy:GetHealth() + stolenHealth)
            enemy:SetMaxHealth(enemy:GetMaxHealth() + stolenHealth)
        end
    end)
end
