local Catalog = {}

export type Record = {
    Id: string,
    DataKey: string,
    ShopKey: string,
    Name: string,
    Family: string,
    SearchText: string?,
    RestockAt: number?,
    EndTime: number?,
    EndUpdate: number?,
    Event: boolean?,
    Rift: boolean?,
    Favorited: boolean?,
    LayoutOrder: number?
}

function Catalog.Id(dataKey: string, shopKey: string): string
    return `{#dataKey}:{dataKey}{shopKey}`
end

function Catalog.SplitId(id: string): (string, string)
    local length, prefixEnd = id:match("^(%d+):()")
    local dataEnd = prefixEnd + tonumber(length) - 1
    return id:sub(prefixEnd, dataEnd), id:sub(dataEnd + 1)
end

function Catalog.FamilyName(dataKey: string): string
    return (dataKey:gsub("(%l)(%u)", "%1 %2"))
end

function Catalog.RestockAt(interval: number?, now: number): number?
    if type(interval) ~= "number" or not math.isfinite(interval) or interval <= 0 then
        return nil
    end
    return (math.floor(now / interval) + 1) * interval
end

function Catalog.Keys(shopData): { [string]: { DataKey: string, ShopKey: string } }
    local output = {}
    for dataKey, group in shopData or {} do
        if type(dataKey) ~= "string" or type(group) ~= "table" then
            continue
        end
        for shopKey, definition in group.Shops or {} do
            if type(shopKey) == "string" and type(definition) == "table" then
                output[Catalog.Id(dataKey, shopKey)] = { DataKey = dataKey, ShopKey = shopKey }
            end
        end
    end
    return output
end

function Catalog.Matches(text: string, query: string): boolean
    local text = string.lower(text)
    for term in string.lower(query):gmatch("%S+") do
        if not string.find(text, term, 1, true) then
            return false
        end
    end
    return true
end

function Catalog.Order(records: { [string]: Record }, query: string, filter: string, sort: string): { string }
    local output = {}
    for id, record in records do
        if filter == "Favorites" and not record.Favorited then
            continue
        end
        if filter == "Events" and not record.Event then
            continue
        end
        if filter == "Rifts" and not record.Rift then
            continue
        end
        if filter == "Restocking" and not record.RestockAt then
            continue
        end
        local text = record.SearchText or `{record.Name} {record.Family}`
        if Catalog.Matches(text, query) then
            table.insert(output, id)
        end
    end

    table.sort(output, function(a, b)
        local left, right = records[a], records[b]
        if (left.Favorited == true) ~= (right.Favorited == true) then
            return left.Favorited == true
        end
        if sort == "Restock" then
            local leftTime, rightTime = left.RestockAt or math.huge, right.RestockAt or math.huge
            if leftTime ~= rightTime then
                return leftTime < rightTime
            end
        elseif sort == "Ending Soon" then
            -- Update-based schedules have no timestamp; keep their order separate from
            -- timed events.
            local leftType = if left.EndTime then 1 elseif left.EndUpdate then 2 else 3
            local rightType = if right.EndTime then 1 elseif right.EndUpdate then 2 else 3
            if leftType ~= rightType then
                return leftType < rightType
            end
            local leftEnd = left.EndTime or left.EndUpdate or math.huge
            local rightEnd = right.EndTime or right.EndUpdate or math.huge
            if leftEnd ~= rightEnd then
                return leftEnd < rightEnd
            end
        end
        local leftName, rightName = string.lower(left.Name), string.lower(right.Name)
        if leftName ~= rightName then
            return leftName < rightName
        end
        return a < b
    end)
    return output
end

function Catalog.OrderSubShops(shops, allowed, query: string?): { string }
    local output = {}
    for key, definition in shops or {} do
        if allowed and not allowed[key] then
            continue
        end
        if Catalog.Matches(`{definition.Name or key} {key}`, query or "") then
            table.insert(output, key)
        end
    end
    table.sort(output, function(a, b)
        local left, right = shops[a], shops[b]
        local leftOrder, rightOrder = left.Index or left.LayoutOrder or 0, right.Index or right.LayoutOrder or 0
        if leftOrder ~= rightOrder then
            return leftOrder < rightOrder
        end
        -- Preserve the authored numeric shop sequence, including Shop2 before Shop10.
        local leftPrefix, leftNumber = a:match("^(.-)(%d+)$")
        local rightPrefix, rightNumber = b:match("^(.-)(%d+)$")
        if leftPrefix and leftPrefix == rightPrefix and leftNumber ~= rightNumber then
            return tonumber(leftNumber) < tonumber(rightNumber)
        end
        local leftName, rightName = string.lower(left.Name or a), string.lower(right.Name or b)
        if leftName ~= rightName then
            return leftName < rightName
        end
        return a < b
    end)
    return output
end

function Catalog.OrderItems(items, query: string, sort: string, displayName): { number }
    local output = {}
    for index, item in items or {} do
        local name = displayName(item.Name) or item.Name or ""
        if Catalog.Matches(`{name} {item.Name or ""}`, query) then
            table.insert(output, index)
        end
    end
    table.sort(output, function(a, b)
        if sort == "Name" then
            local left = string.lower(displayName(items[a].Name) or items[a].Name or "")
            local right = string.lower(displayName(items[b].Name) or items[b].Name or "")
            if left ~= right then
                return left < right
            end
        end
        return a < b
    end)
    return output
end

return Catalog
