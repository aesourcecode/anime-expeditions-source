local MAX_STRING_LENGTH = 1000
local MAX_REPR_LENGTH = 200
local MAX_TABLE_DEPTH = 20
local MAX_TABLE_ENTRIES = 500
local MAX_DESCRIBE_ENTRIES = 20

local ArgumentGuard = {}

-- Whitelisted nodes allow Instances to be fired
ArgumentGuard.InstanceWhitelist = {
    INTERACTABLE_TRIGGERED = true
}

-- Per-node overrides for table size checks. Bulk sell accepts large ID maps so the server
-- can process up to its own cap and warn instead of dropping the request.
ArgumentGuard.TableEntryLimits = {
    ASSET_SELL_TABLE = 10_000
}

local function safeTruncate(text: string, maxLength: number): string
    if #text <= maxLength then
        return text
    end

    local cut = maxLength
    while cut > 0 and utf8.len(text:sub(1, cut)) == nil do
        cut -= 1
    end

    return text:sub(1, cut)
end

local function isValueSafe(value: any, depth: number, id: string?): (boolean, string?)
    local valueType = typeof(value)

    if valueType == "Instance" and not ArgumentGuard.InstanceWhitelist[id] then
        return false, "Instance"
    end

    if valueType == "number" then
        if value ~= value then
            return false, "NaN number"
        end

        return true
    end

    if valueType == "string" then
        if #value > MAX_STRING_LENGTH then
            return false, `string too long ({#value} bytes)`
        end

        if value:find("\0", 1, true) then
            return false, "string contains a null byte"
        end

        if utf8.len(value) == nil then
            return false, "malformed UTF-8 string"
        end

        return true
    end

    if valueType == "table" then
        if depth >= MAX_TABLE_DEPTH then
            return false, "table nested too deep"
        end

        local entryCount = 0
        local maxEntries = (id and ArgumentGuard.TableEntryLimits[id]) or MAX_TABLE_ENTRIES

        for key, nestedValue in value do
            entryCount += 1
            if entryCount > maxEntries then
                return false, "table has too many entries"
            end

            local keySafe, keyReason = isValueSafe(key, depth + 1, id)
            if not keySafe then
                return false, `bad table key ({keyReason})`
            end

            local nestedSafe, nestedReason = isValueSafe(nestedValue, depth + 1, id)
            if not nestedSafe then
                return false, nestedReason
            end
        end

        return true
    end

    return true
end

local function sanitizeValue(value: any, depth: number, id: string?): any
    local valueType = typeof(value)

    if valueType == "Instance" and not ArgumentGuard.InstanceWhitelist[id] then
        if value:IsA("Player") then
            return value.UserId
        end
        return value.Name
    end

    if valueType == "number" then
        if value ~= value then
            return 1
        end
    end

    if valueType == "string" then
        if utf8.len(value) == nil or value:find("\0", 1, true) then
            return ""
        end

        if #value > MAX_STRING_LENGTH then
            return safeTruncate(value, MAX_STRING_LENGTH)
        end
    end

    if valueType == "table" then
        if depth >= MAX_TABLE_DEPTH then
            return "{...}"
        end

        local sanitized = {}

        for key, nestedValue in value do
            sanitized[sanitizeValue(key, depth + 1, id)] = sanitizeValue(nestedValue, depth + 1, id)
        end

        return sanitized
    end

    return value
end

local function describeValue(value: any, depth: number): string
    local valueType = typeof(value)

    if valueType == "string" then
        if utf8.len(value) and not value:find("\0", 1, true) then
            return `"{safeTruncate(value, MAX_REPR_LENGTH)}"`
        end

        local bytes = {}
        for i = 1, math.min(#value, 64) do
            table.insert(bytes, string.format("%02X", string.byte(value, i)))
        end

        return "0x" .. table.concat(bytes)
    end

    if valueType == "number" or valueType == "boolean" then
        return tostring(value)
    end

    if valueType == "nil" then
        return "nil"
    end

    if valueType == "table" then
        if depth >= MAX_TABLE_DEPTH then
            return "{...}"
        end

        local parts = {}
        local entryCount = 0

        for key, nestedValue in value do
            entryCount += 1
            if entryCount > MAX_DESCRIBE_ENTRIES then
                table.insert(parts, "...")
                break
            end

            table.insert(parts, `[{describeValue(key, depth + 1)}] = {describeValue(nestedValue, depth + 1)}`)
        end

        return "{" .. table.concat(parts, ", ") .. "}"
    end

    return `<{valueType}>`
end

function ArgumentGuard.Sanitize(args: { any }, id: string?): { any }
    local sanitized = table.create(#args)

    for i: number, v: any in args do
        sanitized[i] = sanitizeValue(v, 0, id)
    end

    return sanitized
end

function ArgumentGuard.Check(args: { any }, id: string?): (boolean, string?)
    for index, value in args do
        local isSafe, reason = isValueSafe(value, 0, id)
        if not isSafe then
            return false, `argument #{index}: {reason}`
        end
    end

    return true
end

function ArgumentGuard.Describe(args: { any }): { string }
    local descriptions = {}

    for index, value in args do
        table.insert(descriptions, `#{index} ({typeof(value)}): {describeValue(value, 0)}`)
    end

    return descriptions
end

return ArgumentGuard
