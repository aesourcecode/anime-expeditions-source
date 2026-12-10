export type Source = {
    Resistance: number,
    Penetration: number
}

const ResistanceMultiplier = {}

const function getEffectiveResistance(source: Source): number
    return source.Resistance * math.clamp(1 - source.Penetration / 100, 0, 1)
end

function ResistanceMultiplier.Get(summedSources: { Source }, multipliedSources: { Source }): number
    local totalResistance = 0
    for _, source in summedSources do
        totalResistance += getEffectiveResistance(source)
    end

    local multiplier = math.max(1 - totalResistance / 100, 0)
    for _, source in multipliedSources do
        multiplier *= math.max(1 - getEffectiveResistance(source) / 100, 0)
    end
    return multiplier
end

return ResistanceMultiplier
