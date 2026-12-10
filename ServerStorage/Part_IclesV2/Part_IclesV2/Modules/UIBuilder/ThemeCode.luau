--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ThemeCode  -  the export code: a theme document packed into a short text a user pastes into
    Discord (one message holds 2,000 characters) and back.
      ThemeCode.encode(doc) -> "PIT1." .. base64url text
      ThemeCode.decode(text) -> a clean document (ThemeSchema.clean), or nil and why
    Every setting the document holds is a record, in ThemeSchema id order, keyed by a varint of
    ((id - previous id) << 3) | wire, so a key is one byte while ids run close. Wires:
      0 varint   a number (zigzag), a choice (its place in the list), a font or a sound (0 for none,
                 twice its place in ThemeSchema.LISTED, or twice an asset number plus one), an asset
      1 colour   three bytes
      2 bytes    a varint length, then: a text, an asset list (count, first id, zigzag deltas: a
                 batch upload's ids lie close), panel placements, property layouts
      3 true, 4 false
    A record whose id this build does not know is skipped by its wire, so an older plugin reads the
    settings it knows. A code is untrusted: decode validates every value through ThemeSchema.
]]

local ThemeSchema = require(script.Parent.ThemeSchema)

local ThemeCode = {}

ThemeCode.PREFIX = "PIT1."

local WIRE_VARINT, WIRE_COLOR, WIRE_BYTES, WIRE_TRUE, WIRE_FALSE = 0, 1, 2, 3, 4

local function newWriter()
    return { bytes = {} }
end

local function writeByte(writer, value)
    table.insert(writer.bytes, value)
end

-- An unsigned whole number in 7-bit groups, low first (exact up to 2^53, the asset ids'
-- range).
local function writeVarint(writer, value)
    repeat
        local low = value % 128
        value = (value - low) / 128
        writeByte(writer, value > 0 and (low + 128) or low)
    until value == 0
end

local function zigzag(value)
    return value >= 0 and value * 2 or -value * 2 - 1
end

local function writeString(writer, text)
    writeVarint(writer, #text)
    for index = 1, #text do
        writeByte(writer, string.byte(text, index))
    end
end

local function assetNumber(id)
    return tonumber(string.match(id, "(%d+)$")) or 0
end

-- A reader that runs past its end stops every later read (`failed`).

local function newReader(bytes, first, last)
    return { bytes = bytes, at = first or 1, last = last or #bytes, failed = false }
end

local function readByte(reader)
    if reader.at > reader.last then
        reader.failed = true
        return 0
    end
    local value = reader.bytes[reader.at]
    reader.at += 1
    return value
end

local function readVarint(reader)
    local value, scale = 0, 1
    for _ = 1, 8 do
        local byte = readByte(reader)
        value += (byte % 128) * scale
        if byte < 128 then
            return value
        end
        scale *= 128
    end
    reader.failed = true
    return 0
end

local function unzigzag(value)
    return value % 2 == 0 and value / 2 or -(value + 1) / 2
end

local function readString(reader)
    local length = readVarint(reader)
    if length > reader.last - reader.at + 1 then
        reader.failed = true
        return ""
    end
    local chars = table.create(length)
    for index = 1, length do
        chars[index] = string.char(readByte(reader))
    end
    return table.concat(chars)
end

local function sortedKeys(map)
    local keys = {}
    for key in pairs(map) do
        table.insert(keys, key)
    end
    table.sort(keys)
    return keys
end

local PAYLOADS = {}

PAYLOADS.text = {
    write = function(writer, value)
        for index = 1, #value do
            writeByte(writer, string.byte(value, index))
        end
    end,
    read = function(reader)
        local chars = {}
        while reader.at <= reader.last do
            table.insert(chars, string.char(readByte(reader)))
        end
        return table.concat(chars)
    end
}

PAYLOADS.assets = {
    write = function(writer, list)
        writeVarint(writer, #list)
        local previous = 0
        for index, id in ipairs(list) do
            local number = assetNumber(id)
            if index == 1 then
                writeVarint(writer, number)
            else
                writeVarint(writer, zigzag(number - previous))
            end
            previous = number
        end
    end,
    read = function(reader)
        local list, previous = {}, 0
        local count = readVarint(reader)
        for index = 1, math.min(count, 256) do
            local number = index == 1 and readVarint(reader) or previous + unzigzag(readVarint(reader))
            previous = number
            table.insert(list, "rbxassetid://" .. string.format("%d", number))
        end
        return list
    end
}

PAYLOADS.placements = {
    write = function(writer, map)
        local keys = sortedKeys(map)
        writeVarint(writer, #keys)
        for _, key in ipairs(keys) do
            local place = map[key]
            writeString(writer, key)
            writeVarint(writer, zigzag(place.x))
            writeVarint(writer, zigzag(place.y))
            writeVarint(writer, place.w)
            writeVarint(writer, place.h)
        end
    end,
    read = function(reader)
        local map = {}
        for _ = 1, math.min(readVarint(reader), 64) do
            local key = readString(reader)
            map[key] = {
                x = unzigzag(readVarint(reader)),
                y = unzigzag(readVarint(reader)),
                w = readVarint(reader),
                h = readVarint(reader)
            }
        end
        return map
    end
}

local LAYOUT_LISTS = { "order", "hidden", "pinned" }
PAYLOADS.propertyLayouts = {
    write = function(writer, map)
        local keys = sortedKeys(map)
        writeVarint(writer, #keys)
        for _, typeName in ipairs(keys) do
            writeString(writer, typeName)
            for _, listName in ipairs(LAYOUT_LISTS) do
                local list = map[typeName][listName] or {}
                writeVarint(writer, #list)
                for _, name in ipairs(list) do
                    writeString(writer, name)
                end
            end
        end
    end,
    read = function(reader)
        local map = {}
        for _ = 1, math.min(readVarint(reader), 64) do
            local layout = {}
            local typeName = readString(reader)
            for _, listName in ipairs(LAYOUT_LISTS) do
                local count = readVarint(reader)
                if count > 0 then
                    layout[listName] = {}
                    for _ = 1, math.min(count, 128) do
                        table.insert(layout[listName], readString(reader))
                    end
                end
            end
            map[typeName] = layout
        end
        return map
    end
}

local function wireOf(entry, value)
    local kind = entry.kind
    if kind == "toggle" then
        return value and WIRE_TRUE or WIRE_FALSE
    elseif kind == "color" then
        return WIRE_COLOR
    elseif kind == "number" or kind == "choice" or ThemeSchema.LISTED[kind] or kind == "asset" then
        return WIRE_VARINT
    end
    return WIRE_BYTES
end

local function writeValue(writer, entry, value)
    local kind = entry.kind
    if kind == "number" then
        writeVarint(writer, zigzag(value))
    elseif kind == "choice" then
        writeVarint(writer, table.find(entry.choices, value) - 1)
    elseif ThemeSchema.LISTED[kind] then
        local place = table.find(ThemeSchema.LISTED[kind], value)
        if value == "" then
            writeVarint(writer, 0)
        else
            writeVarint(writer, place and place * 2 or assetNumber(value) * 2 + 1)
        end
    elseif kind == "asset" then
        writeVarint(writer, value == "" and 0 or assetNumber(value))
    elseif kind == "color" then
        for offset = 2, 6, 2 do
            writeByte(writer, tonumber(string.sub(value, offset, offset + 1), 16))
        end
    elseif kind ~= "toggle" then
        local inner = newWriter()
        PAYLOADS[kind].write(inner, value)
        writeVarint(writer, #inner.bytes)
        for _, byte in ipairs(inner.bytes) do
            writeByte(writer, byte)
        end
    end
end

-- The value a record holds as its entry's kind takes it; nil when the wire does not fit
-- the kind.
local function readValue(reader, entry, wire)
    local kind = entry and entry.kind
    if wire == WIRE_TRUE or wire == WIRE_FALSE then
        if kind ~= "toggle" then
            return nil
        end
        return wire == WIRE_TRUE
    elseif wire == WIRE_COLOR then
        local r, g, b = readByte(reader), readByte(reader), readByte(reader)
        return kind == "color" and string.format("#%02X%02X%02X", r, g, b) or nil
    elseif wire == WIRE_VARINT then
        local number = readVarint(reader)
        if kind == "number" then
            return unzigzag(number)
        elseif kind == "choice" then
            return entry.choices[number + 1]
        elseif kind and ThemeSchema.LISTED[kind] then
            if number == 0 then
                return ""
            elseif number % 2 == 0 then
                return ThemeSchema.LISTED[kind][number // 2]
            end
            return "rbxassetid://" .. string.format("%d", number // 2)
        elseif kind == "asset" then
            return number == 0 and "" or ("rbxassetid://" .. string.format("%d", number))
        end
        return nil
    elseif wire == WIRE_BYTES then
        local length = readVarint(reader)
        local first = reader.at
        local last = first + length - 1
        if last > reader.last then
            reader.failed = true
            return nil
        end
        reader.at = last + 1
        local payload = kind and PAYLOADS[kind]
        if not payload then
            return nil
        end
        local inner = newReader(reader.bytes, first, last)
        local value = payload.read(inner)
        return not inner.failed and value or nil
    end
    reader.failed = true
    return nil
end

-- Base64url without padding: letters, digits, - and _ (nothing Discord formats).

local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
local DIGIT_OF = {}
for index = 1, 64 do
    DIGIT_OF[string.byte(ALPHABET, index)] = index - 1
end

local function toBase64(bytes)
    local out = {}
    for index = 1, #bytes, 3 do
        local a, b, c = bytes[index], bytes[index + 1] or 0, bytes[index + 2] or 0
        local group = a * 65536 + b * 256 + c
        local count = math.min(#bytes - index + 1, 3) + 1
        for digit = 1, count do
            local value = math.floor(group / 64 ^ (4 - digit)) % 64
            table.insert(out, string.sub(ALPHABET, value + 1, value + 1))
        end
    end
    return table.concat(out)
end

local function fromBase64(text)
    local bytes = {}
    local group, count = 0, 0
    for index = 1, #text do
        local value = DIGIT_OF[string.byte(text, index)]
        if value == nil then
            return nil
        end
        group = group * 64 + value
        count += 1
        if count == 4 then
            table.insert(bytes, math.floor(group / 65536) % 256)
            table.insert(bytes, math.floor(group / 256) % 256)
            table.insert(bytes, group % 256)
            group, count = 0, 0
        end
    end
    if count == 1 then
        return nil
    elseif count == 2 then
        table.insert(bytes, math.floor(group / 16) % 256)
    elseif count == 3 then
        table.insert(bytes, math.floor(group / 1024) % 256)
        table.insert(bytes, math.floor(group / 4) % 256)
    end
    return bytes
end

function ThemeCode.encode(doc)
    local clean = ThemeSchema.clean(doc)
    local present = {}
    for _, entry in ipairs(ThemeSchema.ENTRIES) do
        local value = ThemeSchema.get(clean, entry.path)
        if value ~= nil then
            table.insert(present, { entry = entry, value = value })
        end
    end
    table.sort(present, function(first, second)
        return first.entry.id < second.entry.id
    end)
    local writer = newWriter()
    local previous = 0
    for _, record in ipairs(present) do
        writeVarint(writer, (record.entry.id - previous) * 8 + wireOf(record.entry, record.value))
        writeValue(writer, record.entry, record.value)
        previous = record.entry.id
    end
    return ThemeCode.PREFIX .. toBase64(writer.bytes)
end

function ThemeCode.decode(text)
    if type(text) ~= "string" then
        return nil, "not a theme code"
    end
    local body = string.match(text, "^%s*" .. string.gsub(ThemeCode.PREFIX, "%.", "%%.") .. "([%w%-_]*)%s*$")
    if not body then
        return nil, "not a theme code"
    end
    local bytes = fromBase64(body)
    if not bytes then
        return nil, "the code is damaged"
    end
    local reader = newReader(bytes)
    local doc = {}
    local id = 0
    while reader.at <= reader.last and not reader.failed do
        local key = readVarint(reader)
        id += math.floor(key / 8)
        local entry = ThemeSchema.byId[id]
        local value = readValue(reader, entry, key % 8)
        if entry and value ~= nil then
            ThemeSchema.set(doc, entry.path, value)
        end
    end
    if reader.failed then
        return nil, "the code is damaged"
    end
    return ThemeSchema.clean(doc)
end

return ThemeCode
