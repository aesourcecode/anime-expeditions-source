return function(self, cardInfo: {})
    local boss = self.GameClass.MainBossEnemyClass
    if not boss or not next(boss) then
        return
    end

    self.CardMaid:GiveTask(boss:AddResistance(cardInfo.Element, cardInfo.Value))
end
