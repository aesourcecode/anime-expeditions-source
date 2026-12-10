local ShareCode = {}

-- Keep the alphabet, checksum and length fixed so existing lookup codes stay valid.
local ALPHABET = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
local RANDOM_LENGTH = 7
local CODE_LENGTH = RANDOM_LENGTH + 1

local function checksum(code: string): string
    local total = 0
    for index = 1, RANDOM_LENGTH do
        local digit = string.find(ALPHABET, string.sub(code, index, index), 1, true) - 1
        total += digit * (index * 2 - 1)
    end
    local index = total % #ALPHABET + 1
    return string.sub(ALPHABET, index, index)
end

function ShareCode:Generate(random: Random): string
    local characters = table.create(CODE_LENGTH)
    for index = 1, RANDOM_LENGTH do
        local digit = random:NextInteger(1, #ALPHABET)
        characters[index] = string.sub(ALPHABET, digit, digit)
    end
    local body = table.concat(characters)
    return body .. checksum(body)
end

function ShareCode:Normalize(code: any): (string?, string?)
    if typeof(code) ~= "string" or #code > 32 then
        return nil, "Enter an 8-character preset code."
    end
    local normalized = string.upper(string.gsub(code, "[%s%-]", ""))
    normalized = string.gsub(normalized, "O", "0")
    normalized = string.gsub(normalized, "[IL]", "1")
    if #normalized ~= CODE_LENGTH then
        return nil, "Enter an 8-character preset code."
    end
    for index = 1, CODE_LENGTH do
        if not string.find(ALPHABET, string.sub(normalized, index, index), 1, true) then
            return nil, "Check the code and try again."
        end
    end
    if string.sub(normalized, CODE_LENGTH) ~= checksum(normalized) then
        return nil, "Check the code and try again."
    end
    return normalized
end

function ShareCode:Format(code: string): string
    return string.sub(code, 1, 4) .. "-" .. string.sub(code, 5)
end

return ShareCode
