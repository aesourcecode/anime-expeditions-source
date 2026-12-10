return function(self, cardData)
    local isBossAlive = false
    local activeBuffs = {}

    local function isFinalBoss(enemy)
        return enemy:HasTag("RedemptionShard") or enemy:HasTag("SacrificeShard")
    end

    local function applyToUnit(unit)
        activeBuffs[unit] = self:ApplyUnitBuff(unit, {
            Stat = "Damage",
            Value = -0.5,
            Type = "Multiply",
            SourceText = "Boss Enrage"
        })
    end

    -- Buff units placed while the boss is alive
    self:ConnectUnits(function(unit)
        if isBossAlive and not activeBuffs[unit] then
            applyToUnit(unit)
        end
    end)

    -- Detect the final boss
    self:ConnectEnemies(function(enemy)
        if not isFinalBoss(enemy) then
            return
        end
        isBossAlive = true

        for _, gamePlayer in self.GameClass.GamePlayers do
            for _, unit in gamePlayer.GameUnits do
                if not activeBuffs[unit] then
                    applyToUnit(unit)
                end
            end
        end

        enemy.Died:Once(function()
            isBossAlive = false
            for _, buff in activeBuffs do
                if buff and buff.Destroy then
                    buff:Destroy()
                end
            end
            table.clear(activeBuffs)
        end)
    end)
end
