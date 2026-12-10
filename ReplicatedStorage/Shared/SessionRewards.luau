-- Compact reward identities keep session memory proportional to reward types, rather than
-- the number of clears, drops, or individual inventory instances.
local SessionRewards = {}

export type Entry = {
    Asset: string,
    Amount: number,
    Shiny: boolean?
}

export type Snapshot = {
    Version: number,
    Entries: { Entry }
}

function SessionRewards.Key(asset: string, shiny: boolean?): string
    return `{#asset}:{asset}:{if shiny then "Shiny" else "Normal"}`
end

function SessionRewards.AssetFromKey(key: string): string
    local length, start = key:match("^(%d+):()")
    if not length or not start then
        return ""
    end
    return key:sub(start, start + tonumber(length) - 1)
end

function SessionRewards.Normalize(entry: any): Entry?
    if type(entry) ~= "table" then
        return nil
    end

    local asset = entry.Asset
    local amount = if entry.Amount == nil then 1 else entry.Amount
    if type(asset) ~= "string" or #asset == 0 or #asset > 256 then
        return nil
    end
    if type(amount) ~= "number" or amount ~= amount or amount <= 0 or amount == math.huge then
        return nil
    end

    return {
        Asset = asset,
        Amount = amount,
        Shiny = if entry.Shiny == true then true else nil
    }
end

return table.freeze(SessionRewards)
