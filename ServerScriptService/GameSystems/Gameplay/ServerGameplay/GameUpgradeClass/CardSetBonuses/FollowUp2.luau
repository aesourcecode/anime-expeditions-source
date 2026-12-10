local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameUpgradesInfo = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo)

return function(self)
    local bonusInfo = GameUpgradesInfo:GetBonus(script.Name)

    self:ConnectUnits(function(unit)
        unit.Maid:GiveTask(unit:BeforeDamageDealt(function(damageInfo)
            if damageInfo.AttackType ~= "FollowUp" then
                return
            end

            damageInfo.Damage = damageInfo.Damage * (1 + bonusInfo.DamageMulti / 100)

            return damageInfo
        end))
    end)
end
