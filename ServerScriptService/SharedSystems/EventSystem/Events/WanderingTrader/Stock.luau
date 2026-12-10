-- Rolls one player's Wandering Trader shop for one rotation. Pure: the same inputs always
-- give the same shop. Selection rules: docs/5.0/wandering-trader.md ("Stock selection",
-- approved by Ricky 2026-10-28).
local Stock = {}

export type Entry = {
    Name: string,
    Price: number,
    Currency: string,
    Stock: number,
    Rarity: string?,
    Kind: string?,
    -- Units only: the unevolved unit the shards count towards, and how many complete it.
    Unit: string?,
    ShardsNeeded: number?
}
export type Shop = {
    Units: { Entry },
    Items: { Entry },
    Resources: { Entry },
    Cosmetics: { Entry }
}
export type Context = {
    Tuning: any,
    UserId: number,
    Rotation: number,
    RotationStart: number,
    SecretMiss: number,
    -- Returns false for assets that don't exist or belong to a future update.
    IsValidAsset: (name: string) -> boolean,
    -- Returns the unit a completed shard set grants (the first evolution, or the unit
    -- itself).
    GetGrantedUnit: (unit: string) -> string
}

function Stock.GetSeed(userId: number, rotation: number): number
    return ((userId % 1_000_003) * 7_919 + rotation * 104_729) % 2_147_483_647
end

-- Index picked from a list of weights (any scale). Zero or bad weights are never picked.
local function pickIndex(random: Random, weights: { number }): number?
    local total = 0
    for _, weight in weights do
        if weight > 0 then
            total += weight
        end
    end
    if total <= 0 then
        return nil
    end
    local roll = random:NextNumber() * total
    for index, weight in weights do
        if weight <= 0 then
            continue
        end
        roll -= weight
        if roll < 0 then
            return index
        end
    end
    return #weights
end

local function sortedByName<T>(list: { T }): { T }
    local output = table.clone(list)
    table.sort(output, function(a: any, b: any)
        return a.Name < b.Name
    end)
    return output
end

local function rollUnits(random: Random, context: Context): ({ Entry }, boolean)
    local tuning = context.Tuning
    local config = tuning.Config
    local pool = {}
    for _, entry in sortedByName(tuning.Units) do
        if tuning.GetUnitWeight(entry) > 0 and context.IsValidAsset(entry.Name) then
            table.insert(pool, entry)
        end
    end

    local count = math.min(pickIndex(random, config.UnitCountWeights) or 1, #pool)
    local pity = config.SecretPityAfter or 0
    local forceSecret = pity > 0 and context.SecretMiss >= pity
    local output = {}
    local hasSecret = false

    for slot = 1, count do
        local candidates = {}
        local weights = {}
        for index, entry in pool do
            if slot == 1 and forceSecret and entry.Rarity ~= "Secret" then
                continue
            end
            table.insert(candidates, index)
            table.insert(weights, tuning.GetUnitWeight(entry))
        end
        if #candidates == 0 then
            -- No Secret left to force: fall back to the whole pool.
            for index, entry in pool do
                table.insert(candidates, index)
                table.insert(weights, tuning.GetUnitWeight(entry))
            end
        end
        local picked = pickIndex(random, weights)
        if not picked then
            break
        end
        local entry = table.remove(pool, candidates[picked]) :: any
        local shardIndex = pickIndex(random, entry.ShardWeights) or 1
        hasSecret = hasSecret or entry.Rarity == "Secret"
        table.insert(output, {
            Name = context.GetGrantedUnit(entry.Name),
            Unit = entry.Name,
            Rarity = entry.Rarity,
            ShardsNeeded = tuning.GetShardsNeeded(entry.Rarity),
            Stock = entry.ShardOptions[shardIndex] or 1,
            Price = entry.Price,
            Currency = entry.Currency
        })
    end
    return output, hasSecret
end

local function rollItems(random: Random, context: Context): { Entry }
    local tuning = context.Tuning
    local config = tuning.Config
    local buckets = { {}, {} } -- 1 = Mythic (and Exclusive), 2 = Secret
    for _, entry in sortedByName(tuning.Items) do
        if context.IsValidAsset(entry.Name) then
            table.insert(buckets[if entry.Rarity == "Secret" then 2 else 1], entry)
        end
    end

    local countIndex = pickIndex(random, config.ItemCountWeights) or 1
    local count = config.ItemCountOptions[countIndex] or config.ItemCountOptions[1] or 0
    local output = {}
    for _ = 1, count do
        local bucketIndex = pickIndex(random, config.ItemRarityWeights) or 1
        local bucket = buckets[bucketIndex]
        if not bucket or #bucket == 0 then
            bucket = buckets[3 - bucketIndex]
        end
        if not bucket or #bucket == 0 then
            break
        end
        local entry = table.remove(bucket, random:NextInteger(1, #bucket)) :: any
        table.insert(output, {
            Name = entry.Name,
            Rarity = entry.Rarity,
            Kind = entry.Kind,
            Stock = 1,
            Price = entry.Price,
            Currency = entry.Currency
        })
    end
    return output
end

local function fixedStock(list: { any }, context: Context, includeEntry: ((any) -> boolean)?): { Entry }
    local output = {}
    for _, entry in list do
        if not context.IsValidAsset(entry.Name) then
            continue
        end
        if includeEntry and not includeEntry(entry) then
            continue
        end
        table.insert(output, {
            Name = entry.Name,
            Stock = entry.Quantity,
            Price = entry.Price,
            Currency = entry.Currency
        })
    end
    return output
end

function Stock.Roll(context: Context): (Shop, boolean)
    local random = Random.new(Stock.GetSeed(context.UserId, context.Rotation))
    local units, hasSecret = rollUnits(random, context)
    local items = rollItems(random, context)
    local periodEnd = context.RotationStart + context.Tuning.GetPeriod()
    local cosmetics = fixedStock(context.Tuning.Cosmetics, context, function(entry)
        return entry.WeekStart == nil or (entry.WeekStart >= context.RotationStart and entry.WeekStart < periodEnd)
    end)
    return {
        Units = units,
        Items = items,
        Resources = fixedStock(context.Tuning.Resources, context),
        Cosmetics = cosmetics
    },
        hasSecret
end

return Stock
