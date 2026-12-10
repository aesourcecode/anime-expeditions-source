local Odds = {}

-- Rates are the luck-adjusted weights used by Banner.RollRarity.
function Odds.Calculate(
    rates: {},
    pool: {},
    levelRequirements: {},
    playerLevel: number,
    hasShinyHunter: boolean,
    pityLimits: {}?,
    currentPity: {}?
): {}
    local normalized = {}
    local locked = {}
    local total = 0
    for rarity, info in rates do
        local requirement = levelRequirements[rarity]
        local isLocked = not hasShinyHunter and requirement ~= nil and playerLevel < requirement
        locked[rarity] = isLocked
        local chance = if isLocked then 0 else info.Chance
        if typeof(chance) ~= "number" or chance < 0 or chance ~= chance or chance == math.huge then
            return { Valid = false, Rates = {}, OutcomeChances = {}, LockedRarities = locked }
        end
        normalized[rarity] = { Chance = chance }
        total += chance
    end
    if total <= 0 then
        return { Valid = false, Rates = {}, OutcomeChances = {}, LockedRarities = locked }
    end
    for _, info in normalized do
        info.Chance *= 100 / total
    end

    local limits = pityLimits or {}
    local pity = currentPity or {}
    local finalRates = {}
    local hasPityGuarantee = false
    for rarity in normalized do
        finalRates[rarity] = { Chance = 0 }
    end
    for rarity, info in normalized do
        if info.Chance <= 0 then
            continue
        end
        local finalRarity = rarity
        -- Match IncrementPity followed by HandlePity, including higher-tier natural
        -- rolls.
        for pityRarity, neededPity in limits do
            if locked[pityRarity] or normalized[pityRarity] == nil then
                continue
            end
            if math.min((pity[pityRarity] or 0) + 1, neededPity) < neededPity then
                continue
            end
            if neededPity > (limits[finalRarity] or 0) then
                finalRarity = pityRarity
            end
        end
        if finalRarity ~= rarity then
            hasPityGuarantee = true
        end
        finalRates[finalRarity].Chance += info.Chance
    end

    local outcomes = {}
    for rarity, info in finalRates do
        local entries = pool[rarity] or {}
        local poolWeight = 0
        for _, entry in entries do
            local weight = entry.Chance
            if typeof(weight) ~= "number" or weight < 0 or weight ~= weight or weight == math.huge then
                return { Valid = false, Rates = {}, OutcomeChances = {}, LockedRarities = locked }
            end
            poolWeight += weight
        end
        if poolWeight <= 0 and info.Chance > 0 then
            return { Valid = false, Rates = {}, OutcomeChances = {}, LockedRarities = locked }
        end
        for _, entry in entries do
            local chance = if poolWeight > 0 then info.Chance * entry.Chance / poolWeight else 0
            outcomes[entry.Asset] = (outcomes[entry.Asset] or 0) + chance
        end
    end
    return {
        Valid = true,
        Rates = finalRates,
        OutcomeChances = outcomes,
        LockedRarities = locked,
        HasPityGuarantee = hasPityGuarantee
    }
end

-- Shows at most two decimal places; a chance that rounds to zero shows as "<0.01%".
function Odds.Format(chance: number): string
    if chance <= 0 then
        return "0%"
    end
    local rounded = math.round(chance * 100) / 100
    if rounded <= 0 then
        return "<0.01%"
    end
    local text = string.format("%.2f", rounded)
    text = string.gsub(text, "0+$", "")
    text = string.gsub(text, "%.$", "")
    return text .. "%"
end

return Odds
