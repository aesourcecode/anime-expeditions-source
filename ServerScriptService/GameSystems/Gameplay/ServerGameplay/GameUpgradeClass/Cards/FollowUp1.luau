return function(self, cardInfo: {})
    if cardInfo.Stack and cardInfo.Stack > 1 then
        return
    end

    self:ConnectUnits(function(unit)
        unit.Maid:GiveTask(unit:BeforeDamageDealt(function(damageInfo)
            if damageInfo.AttackType ~= "FollowUp" then
                return
            end
            local currentCard = self:GetCards().FollowUp1
            local value = currentCard and (currentCard.Value * (currentCard.Stack or 1)) or 0

            damageInfo.Damage = damageInfo.Damage * (1 + value / 100)
            return damageInfo
        end))
    end)
end
