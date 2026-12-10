--[[

MatchRules

Computes wave income and base damage without replicas, clocks, catalogs or a running
match. Engine adapters apply the results and retain ownership of signals and batching.

--]]

const t = require("@packages/t")
const MatchRules = {}

function MatchRules.getWaveIncome(wave: number, maximumIncrease: number): number
    assert(t.number(wave))
    assert(t.number(maximumIncrease))

    if wave > 0 then
        const cappedWave = math.min(wave, maximumIncrease)
        return 200 + 220 * (cappedWave - 1)
    end
    return 0
end

function MatchRules.takeBaseDamage(health: number, shield: number, damage: number): (number, number)
    assert(t.number(health))
    assert(t.number(shield))
    assert(t.number(damage))

    -- A shield consumes the whole hit, including damage beyond its remaining strength.
    if shield > 0 then
        return health, math.max(shield - damage, 0)
    end
    return math.max(health - damage, 0), shield
end

return MatchRules
