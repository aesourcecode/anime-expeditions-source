local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)

return function(self, cardInfo: {})
    local buffs = {}
    for _, stat in cardInfo.Stats do
        table.insert(
            buffs,
            self:GetBuffData({
                Stat = stat,
                Value = cardInfo.Value,
                Type = cardInfo.Type,
                Player = cardInfo.Player
            })
        )
    end

    self:ConnectUnits(function(unit)
        if cardInfo.Player and unit:GetOwner() ~= cardInfo.Player then
            return
        end
        local unitInfo = Information:GetAsset(unit:GetUnitName())
        if not unitInfo or unitInfo.Element ~= cardInfo.Element then
            return
        end

        for _, buffData in buffs do
            self:ApplyUnitBuff(unit, buffData)
        end
    end)
end
