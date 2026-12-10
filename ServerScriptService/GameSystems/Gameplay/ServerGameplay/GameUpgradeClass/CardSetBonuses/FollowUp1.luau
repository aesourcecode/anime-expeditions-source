return function(self)
    self:ConnectUnits(function(unit)
        unit.Maid:GiveTask(unit:BeforeDamageDealt(function(damageInfo)
            if damageInfo.AttackType ~= "FollowUp" then
                return
            end

            damageInfo.IsCrit = true
            local attackUnit = damageInfo.Unit
            if attackUnit and next(attackUnit) then
                damageInfo.Damage = attackUnit:GetCritDamage(damageInfo.Damage)
            end

            return damageInfo
        end))
    end)
end
