local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameUpgradesInfo = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo)

return function(self)
    local bonusInfo = GameUpgradesInfo:GetBonus(script.Name)

    self:ConnectUnits(function(unit)
        if unit:GetElement() ~= "Buff" then
            return
        end

        self:ApplyUnitBuff(unit, {
            Stat = "Range",
            Value = bonusInfo.Multiplier / 100,
            Type = "Multiply"
        })
    end)
end
