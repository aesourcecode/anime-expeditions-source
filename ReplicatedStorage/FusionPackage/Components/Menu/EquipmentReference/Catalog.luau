local Catalog = {}

-- This compact browser intentionally accepts no more than four distinct assets.
-- Unavailable or artless entries are omitted; no placeholder asset is invented.
function Catalog.available(requested: { string }, information: { [string]: any }): { string }
    local result = {}
    local seen: { [string]: boolean } = {}

    for _, asset in requested do
        local info = information[asset]
        if seen[asset] or type(info) ~= "table" or info.Type ~= "Equipment" then
            continue
        end
        local icon = info.Icon or info.Image
        if type(icon) ~= "string" or icon == "" then
            continue
        end

        seen[asset] = true
        table.insert(result, asset)
        if #result == 4 then
            break
        end
    end

    return result
end

function Catalog.resolve(assets: { string }, requested: string?): string?
    if requested and table.find(assets, requested) then
        return requested
    end
    return assets[1]
end

return Catalog
