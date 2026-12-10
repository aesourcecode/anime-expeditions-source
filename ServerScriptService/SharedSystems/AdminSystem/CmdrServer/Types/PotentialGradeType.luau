local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)
local PotentialStats = Information.StatPotential.Stats.Damage

return function(registry)
    local Table = {}

    for potential in PotentialStats do
        table.insert(Table, potential)
    end
    table.sort(Table, function(a, b)
        local infoA = PotentialStats[a]
        local infoB = PotentialStats[b]

        local multiplierA = infoA.Multiplier
        local multiplierB = infoB.Multiplier
        return multiplierA[1] > multiplierB[1]
    end)

    registry:RegisterType("statPotentialGrade", registry.Cmdr.Util.MakeEnumType("statPotentialGrade", Table))
end
