local Metrics = {}

export type Row = {
    ID: string,
    Name: string,
    Asset: string,
    Shiny: boolean?,
    SkinName: string?,
    Transformation: string?,
    AccessoryName: string?,
    OwnerID: number,
    OwnerName: string,
    Upgrade: number,
    IsFarm: boolean,
    Damage: number,
    DPS: number,
    Kills: number,
    Assists: number,
    Yen: number
}

export type Totals = {
    Count: number,
    Damage: number,
    DPS: number,
    Kills: number,
    Assists: number,
    Yen: number
}

Metrics.Columns = table.freeze({ "Damage", "DPS", "Kills", "Assists", "Yen" })

local function finite(value: any): number
    if type(value) ~= "number" or value ~= value or math.abs(value) == math.huge then
        return 0
    end
    return math.max(value, 0)
end

function Metrics.Read(data: any, ownerID: number, ownerName: string, name: string, dps: number): Row?
    -- Linked clones already contribute damage to their original unit. Counting them again
    -- would inflate both the chart and the summary.
    if data.IsPhantom or data.IsClone or data.HiddenUnitManager then
        return nil
    end
    local asset = data.UnitData and data.UnitData.Asset
    if type(asset) ~= "string" or data.ID == nil then
        return nil
    end

    return {
        ID = tostring(data.ID),
        Name = name,
        Asset = asset,
        Shiny = data.UnitData.Shiny == true,
        SkinName = if type(data.SkinName) == "string" then data.SkinName else nil,
        Transformation = if type(data.Transformation) == "string" then data.Transformation else nil,
        AccessoryName = if type(data.AccessoryName) == "string" then data.AccessoryName else nil,
        OwnerID = ownerID,
        OwnerName = ownerName,
        Upgrade = finite(data.Upgrade),
        IsFarm = data.IsFarm == true,
        Damage = finite(data.TotalDamage),
        DPS = finite(dps),
        Kills = finite(data.Kills),
        Assists = finite(data.Assists),
        Yen = finite(data.TotalFarmYen)
    }
end

function Metrics.Equal(a: Row?, b: Row?): boolean
    if a == b then
        return true
    end
    if a == nil or b == nil then
        return false
    end
    for key, value in a :: any do
        if (b :: any)[key] ~= value then
            return false
        end
    end
    for key, value in b :: any do
        if (a :: any)[key] ~= value then
            return false
        end
    end
    return true
end

function Metrics.Order(
    rows: { [string]: Row },
    localUserID: number,
    team: boolean,
    search: string,
    metric: string,
    ascending: boolean
): ({ string }, Totals)
    local order = {}
    local totals: Totals = { Count = 0, Damage = 0, DPS = 0, Kills = 0, Assists = 0, Yen = 0 }
    local query = string.lower(string.sub(search, 1, 80))
    local sortKey = if table.find(Metrics.Columns, metric) then metric else "Damage"

    for id, row in rows do
        if not team and row.OwnerID ~= localUserID then
            continue
        end
        -- Search narrows the list; totals and contribution shares keep the same ownership
        -- scope, so typing does not change what 100% means.
        totals.Count += 1
        for _, key in Metrics.Columns do
            (totals :: any)[key] += (row :: any)[key]
        end
        if query == "" or string.find(string.lower(row.Name .. " " .. row.OwnerName), query, 1, true) then
            table.insert(order, id)
        end
    end

    table.sort(order, function(a, b)
        local valueA, valueB = (rows[a] :: any)[sortKey], (rows[b] :: any)[sortKey]
        if valueA ~= valueB then
            return if ascending then valueA < valueB else valueA > valueB
        end
        if rows[a].Name ~= rows[b].Name then
            return rows[a].Name < rows[b].Name
        end
        local numberA, numberB = tonumber(a), tonumber(b)
        if numberA and numberB and numberA ~= numberB then
            return numberA < numberB
        end
        return a < b
    end)
    return order, totals
end

function Metrics.SameOrder(a: { string }, b: { string }): boolean
    if #a ~= #b then
        return false
    end
    for index, id in a do
        if b[index] ~= id then
            return false
        end
    end
    return true
end

return table.freeze(Metrics)
