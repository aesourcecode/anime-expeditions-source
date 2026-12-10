--[[

RiftMath

The number crunching for the Rift nodes, kept away from the game so it can be tested.

--]]

const t = require("@packages/t")

export type Reward = {
    Asset: string,
    Amount: number?,
    Chance: number?
}

const RiftMath = {}

-- Percent, capped to 0-100
function RiftMath.goblinSpawnChance(baseChance: number, bonus: number): number
    assert(t.number(baseChance))
    assert(t.number(bonus))
    return math.clamp(baseChance + bonus, 0, 100)
end

-- How much of a goblin's drops are left after it's been alive aliveTime seconds. Loses
-- lossPercent every interval, never below 0
function RiftMath.goblinDropMultiplier(aliveTime: number, lossPercent: number, interval: number): number
    assert(t.number(aliveTime))
    assert(t.number(lossPercent))
    assert(t.number(interval))
    if interval <= 0 then
        return 1
    end
    const steps = math.floor(math.max(aliveTime, 0) / interval)
    return math.max(0, 1 - steps * lossPercent / 100)
end

-- amount * multiplier as a whole number. The leftover fraction is a chance to round up,
-- so 2.4 gives 3 about 40% of the time. roll is 0-1
function RiftMath.scaleAmount(amount: number, multiplier: number, roll: number): number
    const scaled = math.max(0, amount * multiplier)
    const whole = math.floor(scaled)
    return if roll < scaled - whole then whole + 1 else whole
end

-- Rolls each reward's Chance and scales its Amount. Returns { Asset, Amount } for the
-- ones that dropped
function RiftMath.rollRewards(rewards: { Reward }, multiplier: number, random: Random): { Reward }
    const dropped = {}
    for _, reward in rewards do
        if reward.Chance and random:NextNumber() * 100 >= reward.Chance then
            continue
        end
        const amount = RiftMath.scaleAmount(reward.Amount or 1, multiplier, random:NextNumber())
        if amount > 0 then
            table.insert(dropped, { Asset = reward.Asset, Amount = amount })
        end
    end
    return dropped
end

-- Every rate stored enemies turn into one elite. Returns (normal, elite) counts
function RiftMath.splitElites(count: number, rate: number?): (number, number)
    if not rate or rate < 1 then
        return count, 0
    end
    const elites = count // rate
    return count - elites * rate, elites
end

-- Picks up to count of the candidates, ones isPriority likes go first. Random within each
-- group
function RiftMath.pickFavored<T>(candidates: { T }, count: number, random: Random, isPriority: ((T) -> boolean)?): { T }
    const first, rest = {}, {}
    for _, candidate in candidates do
        table.insert(if isPriority and isPriority(candidate) then first else rest, candidate)
    end

    const picked = {}
    for _, group in { first, rest } do
        while #group > 0 and #picked < count do
            const index = random:NextInteger(1, #group)
            table.insert(picked, group[index])
            group[index] = group[#group]
            group[#group] = nil
        end
    end
    return picked
end

return table.freeze(RiftMath)
