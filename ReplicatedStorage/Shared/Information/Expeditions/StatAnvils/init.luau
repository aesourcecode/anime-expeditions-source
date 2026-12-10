local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Constants = require(FusionPackage:WaitForChild("Constants"))
local LootPlan = require(ReplicatedStorage.Shared.LootPlan)

local StatAnvils = {}
StatAnvils.Stats = require(script.Stats)

StatAnvils.StatRanges = {
    Epic = {
        Default = { 1, 4 },
        SPA = { 1, 3 },
        Range = { 1.0, 4.0 },
        CritDamage = { 5, 9 },
        EXPMultiplier = { 3, 6 }
    },
    Legendary = {
        Default = { 5, 7 },
        SPA = { 4, 6 },
        Range = { 5.0, 7.0 },
        CritDamage = { 10, 14 },
        EXPMultiplier = { 7, 10 }
    },
    Mythic = {
        Default = { 8, 10 },
        SPA = { 7, 9 },
        Range = { 8.0, 10.0 },
        CritDamage = { 15, 20 },
        EXPMultiplier = { 11, 14 }
    },
    Rainbow = {
        Default = { 11, 13 },
        SPA = { 10, 12 },
        Range = { 11, 13 },
        CritDamage = { 21, 25 },
        EXPMultiplier = { 15, 20 }
    }
}

StatAnvils.Rarities = {
    Epic = { Weight = 60 },
    Legendary = { Weight = 30 },
    Mythic = { Weight = 10 }
}
StatAnvils.BaseRainbowChance = 1

function StatAnvils:GetRainbowChance(purchaseCount: number, anvilBuffs: {}, blockRainbow: boolean?): number
    if blockRainbow or StatAnvils:HasRainbowAnvil(anvilBuffs) then
        return 0
    end
    return math.floor(0.75 * math.pow(1.15, purchaseCount))
end

function StatAnvils:HasRainbowAnvil(anvilBuffs: {}): boolean
    for _, buff in anvilBuffs do
        if buff.Rarity == "Rainbow" then
            return true
        end
    end
    return false
end

function StatAnvils:GetCappedStats(anvilBuffs: {}?): { [string]: boolean }
    local anvilBuffs = anvilBuffs or {}
    local capped = {}

    for stat, statInfo in self.Stats do
        if not statInfo.Cap then
            continue
        end

        local total = 0
        for _, buff in anvilBuffs do
            if buff.Stat == stat then
                local rawValue = statInfo.Type == "Add" and buff.Value or buff.Value * 100
                total += math.abs(rawValue)
            end
        end

        if total >= statInfo.Cap then
            capped[stat] = true
        end
    end

    return capped
end

function StatAnvils:GetRarityFromValue(statName: string, value: number): keyof<typeof(StatAnvils.Rarities)>
    for rarity, statRanges in StatAnvils.StatRanges do
        local valueRange = statRanges[statName] or statRanges.Default
        local min, max = valueRange[1], valueRange[2]

        if value >= min and value <= max then
            return rarity
        end
    end
    return "Epic"
end

function StatAnvils:GetValueFromRarity(statName: string, rarity: string, range: number?): number
    local statRanges = StatAnvils.StatRanges[rarity] or StatAnvils.StatRanges.Epic
    local statRange = statRanges[statName] or statRanges.Default
    if range then
        local min, max = statRange[1], statRange[2]
        return min + (max - min) * math.clamp(range, 0, 1)
    end
    return statRange[1]
end

-- Return's the maximum number the stat is able to have a value of e.g if SPA has a cap of
-- 50 and you have 49, it has a ceiling of 1
function StatAnvils:GetStatCeiling(stat: string, anvilBuffs: {}?): number?
    local statInfo = self.Stats[stat]
    if not statInfo or not statInfo.Cap then
        return nil
    end

    local total = 0
    for _, buff in anvilBuffs or {} do
        if buff.Stat == stat then
            local rawValue = statInfo.Type == "Add" and buff.Value or buff.Value * 100
            total += math.abs(rawValue)
        end
    end

    return math.max(0, statInfo.Cap - total)
end

-- Roll x random stat options for the player to pick from
function StatAnvils:RollOptions(
    count: number,
    excludedKeys: {}?,
    bonusStatRange: number,
    anvilBuffs: {},
    purchaseCount: number,
    blockRainbow: boolean?
)
    count = count or 3
    bonusStatRange = bonusStatRange or 0
    excludedKeys = excludedKeys or {}
    anvilBuffs = anvilBuffs or {}

    local rarityPlan = LootPlan.newSingle()
    for rarity, info in self.Rarities do
        rarityPlan:AddLoot(rarity, info.Weight)
    end

    local lockedRarity = rarityPlan:GetRandomLoot()

    local plan = LootPlan.newSingle()
    local cappedStats = StatAnvils:GetCappedStats(anvilBuffs)
    for stat, statInfo in self.Stats do
        if excludedKeys[stat] then
            continue
        end
        if cappedStats[stat] then
            continue
        end
        plan:AddLoot(stat, 1)
    end

    if plan.LootCount == 0 then
        return {}
    end

    local chosen = {}
    local usedKeys = {}
    local attempts = 0
    local maxAttempts = math.max(plan.LootCount * 3, count * 10)

    local random = Random.new()

    local rainbowChance = StatAnvils:GetRainbowChance(purchaseCount, anvilBuffs, blockRainbow)
    if rainbowChance > 0 and random:NextNumber(0, 100) < rainbowChance then
        lockedRarity = "Rainbow"
    end

    while #chosen < count and attempts < maxAttempts do
        attempts += 1
        local stat = plan:GetRandomLoot()
        if usedKeys[stat] then
            continue
        end
        usedKeys[stat] = true

        local rarity = lockedRarity
        local rarityRanges = self.StatRanges[rarity]
        local range = (rarityRanges and rarityRanges[stat]) or rarityRanges.Default
        local value = (range[1] + bonusStatRange) + math.random() * (range[2] - range[1])
        value = math.round(value * 10) / 10

        local statCeiling = StatAnvils:GetStatCeiling(stat, anvilBuffs)
        if statCeiling then
            value = math.min(value, statCeiling)
            value = math.round(value * 10) / 10
        end

        local statInfo = self.Stats[stat]
        table.insert(chosen, {
            Stat = stat,
            Rarity = rarity,
            Value = value,
            Type = statInfo.Type,
            StatInfo = statInfo
        })
    end

    return chosen
end

function StatAnvils:Roll(
    amount: number?,
    excludedKeys: {}?,
    bonusStatRange: number?,
    anvilBuffs: {}?,
    purchaseCount: number?,
    blockRainbow: boolean?
)
    local excluded = table.clone(excludedKeys or {})
    local pool = {}

    for _, option in
        StatAnvils:RollOptions(amount or 3, excluded, bonusStatRange, anvilBuffs, purchaseCount or 0, blockRainbow)
    do
        table.insert(pool, StatAnvils:CreateData(option.Stat, option.Value, option.StatInfo, option.Rarity))
    end
    return pool
end

function StatAnvils:CreateData(
    statName: string,
    value: number,
    statInfo: typeof(StatAnvils.Stats.Damage)?,
    rarity: string?,
    isRainbow: boolean?
)
    local statInfo = statInfo or StatAnvils.Stats[statName]
    local unit = statInfo.Modifier == "Flat" and "" or "%"
    local prefix = statInfo.Minus and "" or "+"
    local cap = statInfo.Cap
    local displayName = Constants.StatDisplayNames[statName] or statName

    local value = statInfo.Minus and -value or value
    local capText = cap and `(Cap of {cap}{unit})` or ``
    local rarity = isRainbow and "Rainbow" or rarity or StatAnvils:GetRarityFromValue(statName, value)

    return {
        Name = displayName,
        Description = `Gain {prefix}$Value{unit} {displayName} {capText}`,
        Icon = statInfo.Icon,
        Gradient = statInfo.Gradient,
        Rarity = rarity,
        Stat = statName,
        Value = value,
        StatInfo = statInfo,
        CardStyle = "Anvil"
    }
end

function StatAnvils:GetPrice(ownedAnvils: number, hasDiscount: boolean): number
    local price = 5000 * (1 + ownedAnvils)
    if hasDiscount then
        price *= 0.9
    end
    return price
end

return StatAnvils
