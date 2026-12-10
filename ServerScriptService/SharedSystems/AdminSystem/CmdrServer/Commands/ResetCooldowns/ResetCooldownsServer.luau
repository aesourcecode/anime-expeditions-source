local CooldownClass = require(game:GetService("ServerScriptService").GameSystems.CooldownSystem.CooldownClass)

return function(context)
    local allCooldowns = CooldownClass.GetAll()
    for replicaId, cooldowns in allCooldowns do
        for _, cooldown in cooldowns do
            cooldown.Ended:Fire()
        end
    end

    CooldownClass.DestroyAll()
    return `Success`
end
