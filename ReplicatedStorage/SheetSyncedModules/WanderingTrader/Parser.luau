-- "Wandering Trader" tab: one row per entry, Section = Config | Unit | Item | Resource |
-- Cosmetic. SheetSync's TypeTransform turns "1" into 1 and "1, 2" into { "1", "2" }, so
-- every value is normalised here. Bad rows are skipped with a warning; this never errors.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tuning = require(ReplicatedStorage.Shared.Information.Events.WanderingTrader.Tuning) :: any

const RARITIES = { Mythic = true, Exclusive = true, Secret = true }

local function warnRow(index: number, message: string)
    warn(`[WanderingTrader sheet] row {index + 1}: {message}`)
end

local function toNumber(value: any): number?
    if type(value) == "number" then
        return value
    elseif type(value) == "string" then
        return tonumber((string.gsub(value, "^%s*(.-)%s*$", "%1")))
    end
    return nil
end

-- Accepts 7, "7", "1, 2" or { "1", "2" }. Returns nil if any part isn't a number.
local function toNumberList(value: any): { number }?
    local parts: { any }
    if type(value) == "table" then
        parts = value
    elseif type(value) == "string" then
        parts = string.split(value, ",")
    elseif type(value) == "number" then
        parts = { value }
    else
        return nil
    end
    local output = {}
    for _, part in parts do
        local number = toNumber(part)
        if not number then
            return nil
        end
        table.insert(output, number)
    end
    return if #output > 0 then output else nil
end

local function toText(value: any): string?
    if type(value) == "string" and value ~= "" then
        return value
    elseif type(value) == "number" then
        return tostring(value)
    end
    return nil
end

local function getPrice(row: { [string]: any }, index: number): (number?, string)
    local price = toNumber(row["Price"])
    if not price or price < 0 then
        warnRow(index, "missing or invalid Price")
        return nil, ""
    end
    return price, toText(row["Currency"]) or "Gem"
end

local Sections = {}

function Sections.Config(output, row, index: number, name: string)
    if Tuning.DefaultConfig[name] == nil then
        warnRow(index, `unknown config key {name}, kept the default`)
        return
    end
    local value = if Tuning.ListKeys[name] then toNumberList(row["Value"]) else toNumber(row["Value"])
    if value == nil then
        warnRow(index, `invalid value for {name}, kept the default`)
        return
    end
    output.Config[name] = value
end

function Sections.Unit(output, row, index: number, name: string)
    local rarity = toText(row["Rarity"])
    if not rarity or not RARITIES[rarity] then
        warnRow(index, `unit {name} has an unknown Rarity`)
        return
    end
    local options = toNumberList(row["Shard Options"]) or { 1 }
    local weights = toNumberList(row["Shard Chances"]) or { 100 }
    if #options ~= #weights then
        warnRow(index, `unit {name} has {#options} Shard Options but {#weights} Shard Chances`)
        return
    end
    local price, currency = getPrice(row, index)
    if not price then
        return
    end
    table.insert(output.Units, {
        Name = name,
        Rarity = rarity,
        Weight = toNumber(row["Weight"]),
        ShardOptions = options,
        ShardWeights = weights,
        Price = price,
        Currency = currency
    })
end

function Sections.Item(output, row, index: number, name: string)
    local rarity = toText(row["Rarity"])
    if not rarity or not RARITIES[rarity] then
        warnRow(index, `item {name} has an unknown Rarity`)
        return
    end
    local price, currency = getPrice(row, index)
    if not price then
        return
    end
    table.insert(output.Items, {
        Name = name,
        Rarity = rarity,
        Kind = toText(row["Kind"]) or "Item",
        Price = price,
        Currency = currency
    })
end

local function stockEntry(row, index: number, name: string, defaultQuantity: number?): { [string]: any }?
    local quantity = toNumber(row["Quantity"]) or defaultQuantity
    if not quantity or quantity < 1 then
        warnRow(index, `{name} needs a Quantity of at least 1`)
        return nil
    end
    local price, currency = getPrice(row, index)
    if not price then
        return nil
    end
    return {
        Name = name,
        Quantity = math.floor(quantity),
        Price = price,
        Currency = currency
    }
end

function Sections.Resource(output, row, index: number, name: string)
    local entry = stockEntry(row, index, name, nil)
    if entry then
        table.insert(output.Resources, entry)
    end
end

function Sections.Cosmetic(output, row, index: number, name: string)
    local entry = stockEntry(row, index, name, 1)
    if not entry then
        return
    end
    local weekText = toText(row["Week Start (UTC)"])
    if weekText then
        local weekStart = Tuning.ParseDate(weekText)
        if not weekStart then
            warnRow(index, `cosmetic {name} has an invalid Week Start {weekText} (use YYYY-MM-DD)`)
            return
        end
        entry.WeekStart = weekStart
    end
    table.insert(output.Cosmetics, entry)
end

return function(rows: { { [string]: any } })
    local output = {
        Config = {},
        Units = {},
        Items = {},
        Resources = {},
        Cosmetics = {}
    }

    for index, row in rows do
        local section = toText(row["Section"])
        local name = toText(row["Name"])
        if not section and not name then
            continue
        end
        if row["Enabled"] == false then
            continue
        end
        local handler = section and Sections[section]
        if not handler then
            warnRow(index, `unknown Section {tostring(section)}`)
            continue
        end
        if not name then
            warnRow(index, `{section} row has no Name`)
            continue
        end

        local ok, err = pcall(handler, output, row, index, name)
        if not ok then
            warnRow(index, `skipped: {err}`)
        end
    end

    return output
end
