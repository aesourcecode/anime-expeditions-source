local ServerScriptService = game:GetService("ServerScriptService")
local BuffClass = require(ServerScriptService.GameSystems.BuffSystem.BuffClass)

return function(self, cardInfo: {})
    local turretDamageBonus = cardInfo.TurretDamage or 0

    local turretSystem = self.GameClass.Systems["BaseTurretSystem"]
    if not turretSystem or not turretSystem.Unit then
        return
    end

    BuffClass.new({
        Stat = "Damage",
        Value = turretDamageBonus / 100,
        Type = "Multiply",
        TimeManager = self.GameClass.TimeManager,
        SourceText = `Card Buff`
    }):Apply(turretSystem.Unit)
end
