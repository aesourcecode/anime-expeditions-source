return function(self, buffData)
    self:ConnectUnits(function(unit)
        unit.Maid:GiveTask(unit:BeforeDamageDealt(function(damageInfo)
            if damageInfo.AttackType ~= "FollowUp" then
                return
            end
            damageInfo.Damage = damageInfo.Damage * (1 + buffData.Value / 100)
            return damageInfo
        end))
    end)
end
