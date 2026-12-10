local lowerCache: { [string]: string } = {}

local function getLower(value: string): string
    local cached = lowerCache[value]
    if cached ~= nil then
        return cached
    end

    local lowered = string.lower(value)
    lowerCache[value] = lowered
    return lowered
end

return function<T>(
    toSearch: { [string]: T },
    searchText: string?,
    processedKeys: { [string]: { string } }?
): { [string]: T }
    searchText = searchText or ""
    if searchText == "" then
        return toSearch
    end

    local query = string.lower(searchText)
    local output = {}

    for key, value in toSearch do
        local matched = false

        if processedKeys then
            local searchTerms = processedKeys[key]

            if searchTerms ~= nil then
                for _, searchTerm in searchTerms do
                    if string.find(getLower(searchTerm), query, 1, true) ~= nil then
                        matched = true
                        break
                    end
                end
            end
        else
            if string.find(getLower(key), query, 1, true) ~= nil then
                matched = true
            end
        end

        if matched then
            output[key] = value
        end
    end

    return output
end
