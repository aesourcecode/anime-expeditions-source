local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)

return function(registry)
    local statusEffectNames = {}

    for effectName in Information.StatusEffects.Effects do
        table.insert(statusEffectNames, effectName)
    end
    table.sort(statusEffectNames)

    registry:RegisterType("statusEffect", registry.Cmdr.Util.MakeEnumType("statusEffect", statusEffectNames))
end
