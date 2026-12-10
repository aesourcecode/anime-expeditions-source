local EquipmentRollTransfer = {}

-- Keep each target slot's valid stat type; only the normalized quality roll is inherited.
function EquipmentRollTransfer.Apply(targetStats: {}, sourceStats: {}): ({}, number)
    local output = {}
    local inherited = 0

    for index, targetStat in targetStats do
        local stat = table.clone(targetStat)
        local sourceStat = sourceStats[index]
        if sourceStat then
            local value = sourceStat.Value
            assert(
                type(value) == "number" and value == value and value >= 0 and value <= 1,
                "Invalid inherited equipment roll"
            )
            stat.Value = value
            inherited += 1
        end
        output[index] = stat
    end
    return output, inherited
end

return EquipmentRollTransfer
