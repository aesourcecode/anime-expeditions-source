return function(self, cardData)
    local isBossAlive = false
    local removeSpeedBuffs = {}

    local function isFinalBoss(enemy)
        return enemy:HasTag("RedemptionShard") or enemy:HasTag("SacrificeShard")
    end

    local function applyToEnemy(enemy)
        local bonus = enemy:GetBaseHealth() * (cardData.Value / 100)
        enemy:SetMaxHealthScaled(enemy:GetMaxHealth() + bonus)
        removeSpeedBuffs[enemy] = enemy:AddDebuff("Speed", -(cardData.Value2 / 100))
    end

    self:ConnectEnemies(function(enemy)
        if isFinalBoss(enemy) then
            isBossAlive = true

            for _, otherEnemy in self.GameClass.Enemies do
                if not removeSpeedBuffs[otherEnemy] then
                    applyToEnemy(otherEnemy)
                end
            end

            enemy.Died:Once(function()
                isBossAlive = false
                for _, removeSpeed in removeSpeedBuffs do
                    removeSpeed()
                end
                table.clear(removeSpeedBuffs)
            end)
            return
        end

        if isBossAlive and not removeSpeedBuffs[enemy] then
            applyToEnemy(enemy)
        end
    end)
end
