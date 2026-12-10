return function(self, cardInfo: {})
    self:ApplyBuff({
        Stat = "SummonCritDamage",
        Value = cardInfo.Value,
        Type = "Add",
        IgnoreUnitBuff = true
    })
    self:ApplyBuff({
        Stat = "SummonCritChance",
        Value = cardInfo.CritChance,
        Type = "Add",
        IgnoreUnitBuff = true
    })

    -- Do this to put the buffs in the units to visually look at, these currently are not
    -- hooked up anywhere as OF RN Reason is because summonclass doesnt read buffs;
    -- ApplyBuff makes so we can get GetCalculatedStat
    self:ConnectUnits(function(unit)
        self:ApplyUnitBuff(unit, {
            Stat = "SummonCritDamage",
            Value = cardInfo.Value,
            Type = "Add"
        })
        self:ApplyUnitBuff(unit, {
            Stat = "SummonCritChance",
            Value = cardInfo.CritChance,
            Type = "Add"
        })
    end)
end
