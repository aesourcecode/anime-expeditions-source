local ServerScriptService = game:GetService("ServerScriptService")
local BuffClass = require(ServerScriptService.GameSystems.BuffSystem.BuffClass)

return function(self, cardInfo: {})
    self:ConnectUnits(function(unit)
        local selfBuffCount = 0
        local lastAttackId = nil

        unit.Maid:GiveTask(unit:BeforeDamageDealt(function(damageInfo)
            if damageInfo.AttackType ~= "FollowUp" then
                return
            end

            local isNewAttack = damageInfo.AttackId ~= lastAttackId
            if not isNewAttack then
                return
            end
            lastAttackId = damageInfo.AttackId

            if selfBuffCount >= 10 then
                return
            end

            selfBuffCount += 1
            BuffClass.new({
                Stat = "Damage",
                Value = cardInfo.Value / 100,
                Type = "Multiply",
                TimeManager = self.GameClass.TimeManager,
                SourceText = "Momentum"
            }):Apply(unit)

            return damageInfo
        end))
    end)
end
