-- Wandering Trader tuning. These fallback tables match the "Wandering Trader" sheet tab;
-- SheetSyncedModules.WanderingTrader replaces them through Tuning.Set when the sheet
-- syncs.
local Tuning = {}

export type UnitEntry = {
    Name: string,
    Rarity: string,
    Weight: number?,
    ShardOptions: { number },
    ShardWeights: { number },
    Price: number,
    Currency: string
}
export type ItemEntry = {
    Name: string,
    Rarity: string,
    Kind: string,
    Price: number,
    Currency: string
}
export type StockEntry = {
    Name: string,
    Quantity: number,
    Price: number,
    Currency: string,
    WeekStart: number?
}
export type Data = {
    Config: { [string]: any }?,
    Units: { UnitEntry }?,
    Items: { ItemEntry }?,
    Resources: { StockEntry }?,
    Cosmetics: { StockEntry }?
}

-- Sunday 1970-01-04 00:00 UTC, so weekly rotations start on Sunday like every other
-- reset.
const EPOCH = 3 * 86400

Tuning.DefaultConfig = {
    PeriodDays = 7,
    OpenHours = 24,
    UnitCountWeights = { 35, 45, 20 },
    ItemCountOptions = { 3, 5 },
    ItemCountWeights = { 65, 35 },
    ItemRarityWeights = { 75, 25 },
    UnitWeightMythic = 10,
    UnitWeightExclusive = 10,
    UnitWeightSecret = 4,
    ShardsNeededMythic = 4,
    ShardsNeededExclusive = 4,
    ShardsNeededSecret = 6,
    SecretPityAfter = 0,
    ConfirmPriceAtLeast = 5000
}
Tuning.ListKeys = {
    UnitCountWeights = true,
    ItemCountOptions = true,
    ItemCountWeights = true,
    ItemRarityWeights = true
}

local function unit(name: string, rarity: string, options: { number }, weights: { number }, price: number): UnitEntry
    return {
        Name = name,
        Rarity = rarity,
        ShardOptions = options,
        ShardWeights = weights,
        Price = price,
        Currency = "Gem"
    }
end

local function item(name: string, rarity: string, kind: string, price: number): ItemEntry
    return {
        Name = name,
        Rarity = rarity,
        Kind = kind,
        Price = price,
        Currency = "Gem"
    }
end

local function resource(name: string, quantity: number, price: number): StockEntry
    return {
        Name = name,
        Quantity = quantity,
        Price = price,
        Currency = "Gem"
    }
end

Tuning.Config = table.clone(Tuning.DefaultConfig)
Tuning.Units = {
    unit("Sugar", "Exclusive", { 1 }, { 100 }, 5000),
    unit("Choso", "Exclusive", { 1 }, { 100 }, 5000),
    unit("Sparkle", "Exclusive", { 1 }, { 100 }, 5000),
    unit("Khun", "Exclusive", { 1 }, { 100 }, 5000),
    unit("Kite", "Exclusive", { 1 }, { 100 }, 5000),
    unit("Grimmjow", "Mythic", { 1, 2 }, { 75, 25 }, 5000),
    unit("Judar", "Mythic", { 1, 2 }, { 75, 25 }, 5000),
    unit("Zeref", "Mythic", { 1, 2 }, { 75, 25 }, 5000),
    unit("WaterMagician", "Mythic", { 1, 2 }, { 85, 15 }, 5000),
    unit("Harribel", "Mythic", { 1, 2 }, { 85, 15 }, 5000),
    unit("Crocodile", "Mythic", { 1, 2 }, { 85, 15 }, 5000),
    unit("Yamamoto", "Mythic", { 1, 2 }, { 85, 15 }, 5000),
    unit("Weather", "Mythic", { 1, 2 }, { 85, 15 }, 5000),
    unit("Itachi", "Secret", { 1, 2 }, { 90, 10 }, 7500),
    unit("Sinbad", "Secret", { 1, 2 }, { 90, 10 }, 7500)
} :: { UnitEntry }
Tuning.Items = {
    item("GrimmjowEquipment", "Secret", "Equipment", 7500),
    item("GrimmjowEVOItem", "Mythic", "Evo", 5000),
    item("JudarEquipment", "Secret", "Equipment", 7500),
    item("JudarEVOItem", "Mythic", "Evo", 5000),
    item("ZerefEquipment", "Secret", "Equipment", 7500),
    item("ZerefEVOItem", "Mythic", "Evo", 5000),
    item("WaterMagicianEquipment", "Secret", "Equipment", 7500),
    item("WaterMagicianEVOItem", "Mythic", "Evo", 5000),
    item("HarribelEquipment", "Secret", "Equipment", 7500),
    item("HarribelEVOItem", "Mythic", "Evo", 5000),
    item("CrocodileEquipment", "Secret", "Equipment", 7500),
    item("CrocodileEVOItem", "Mythic", "Evo", 5000),
    item("YamamotoEquipment", "Secret", "Equipment", 7500),
    item("YamamotoEVOItem", "Mythic", "Evo", 5000),
    item("WeatherEquipment", "Secret", "Equipment", 7500),
    item("WeatherEVOItem", "Mythic", "Evo", 5000),
    item("ItachiEquipment", "Secret", "Equipment", 7500),
    item("ItachiEVOItem", "Secret", "Evo", 7500),
    item("SinbadEquipment", "Secret", "Equipment", 7500),
    item("SinbadEVOItem", "Secret", "Evo", 7500)
} :: { ItemEntry }
Tuning.Resources = {
    resource("TraitReroll", 50, 50),
    resource("StatReroll", 50, 50),
    resource("EquipmentReroll", 50, 50),
    resource("StatLock", 50, 75),
    resource("EquipmentLock", 50, 75),
    resource("SpriteGrey", 150, 15),
    resource("SpriteRainbow", 3, 1500)
} :: { StockEntry }
Tuning.Cosmetics = {} :: { StockEntry }
Tuning.Source = "Fallback"

-- Replaces the tables with parsed sheet data; unknown or missing config keys keep their
-- defaults.
function Tuning.Set(data: Data)
    local config = table.clone(Tuning.DefaultConfig)
    for key, value in data.Config or {} do
        if config[key] ~= nil then
            config[key] = value
        end
    end
    Tuning.Config = config
    Tuning.Units = data.Units or Tuning.Units
    Tuning.Items = data.Items or Tuning.Items
    Tuning.Resources = data.Resources or Tuning.Resources
    Tuning.Cosmetics = data.Cosmetics or {}
    Tuning.Source = "Sheet"
end

function Tuning.GetPeriod(): number
    return math.max(Tuning.Config.PeriodDays, 1) * 86400
end

-- Returns the rotation number and the time it started.
function Tuning.GetRotation(now: number): (number, number)
    local period = Tuning.GetPeriod()
    local rotation = (now - EPOCH) // period
    return rotation, EPOCH + rotation * period
end

function Tuning.GetOpenDuration(): number
    return math.max(Tuning.Config.OpenHours, 0) * 3600
end

function Tuning.IsOpen(now: number): boolean
    -- local _, startTime = Tuning.GetRotation(now) return now - startTime <
    -- Tuning.GetOpenDuration()

    -- return true
    return false -- temporarily disabled
end

-- When the trader leaves (if open) or next arrives (if closed).
function Tuning.GetNextChange(now: number): number
    local _, startTime = Tuning.GetRotation(now)
    if now - startTime < Tuning.GetOpenDuration() then
        return startTime + Tuning.GetOpenDuration()
    end
    return startTime + Tuning.GetPeriod()
end

function Tuning.GetShardsNeeded(rarity: string): number
    return Tuning.Config[`ShardsNeeded{rarity}`] or Tuning.Config.ShardsNeededMythic
end

function Tuning.GetUnitWeight(entry: UnitEntry): number
    return entry.Weight or Tuning.Config[`UnitWeight{entry.Rarity}`] or 0
end

-- "YYYY-MM-DD" (UTC) to a timestamp.
function Tuning.ParseDate(text: string): number?
    local year, month, day = string.match(text, "^(%d%d%d%d)-(%d%d?)-(%d%d?)$")
    if not year then
        return nil
    end
    local ok, result = pcall(DateTime.fromUniversalTime, tonumber(year), tonumber(month), tonumber(day))
    return if ok then result.UnixTimestamp else nil
end

return Tuning
