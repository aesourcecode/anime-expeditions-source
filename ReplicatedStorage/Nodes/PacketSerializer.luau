local bit = bit32

export type SerialTypes =
    "boolean"
    | "uint4"
    | "uint8"
    | "uint16"
    | "uint24"
    | "uint32"
    | "int4"
    | "int8"
    | "int16"
    | "int24"
    | "int32"
    | "float8"
    | "float16"
    | "float32"
    | "double"
    | "double128"
    | "string"
    | "enum"
    | "vector3"
    | "cframe"

local PacketSerializer = {}
PacketSerializer.__index = PacketSerializer

function PacketSerializer.new(enumTable: { unknown }?)
    return setmetatable({
        _bits = {},
        _pos = 0,
        _strings = {},
        _stringIndex = 1,
        _enums = enumTable or {}
    }, PacketSerializer)
end

local typeMap = {
    boolean = 1,
    uint4 = 4,
    uint8 = 8,
    uint16 = 16,
    uint24 = 24,
    uint32 = 32,
    int4 = 4,
    int8 = 8,
    int16 = 16,
    int24 = 24,
    int32 = 32,
    float8 = 8,
    float16 = 16,
    float32 = 32,
    double = 64,
    double128 = 128,
    string = -1,
    enum = -2,
    vector3 = -3,
    cframe = -4
}

function PacketSerializer:_ensureWord()
    if #self._bits == 0 or self._pos >= 32 then
        table.insert(self._bits, 0)
        self._pos = 0
    end
end

function PacketSerializer.Write(self: typeof(PacketSerializer.new()), value: unknown, valueType: SerialTypes)
    if valueType == "string" then
        self._strings[self._stringIndex] = value
        self:Write(self._stringIndex, "uint8")
        self._stringIndex += 1
        return
    elseif valueType == "enum" then
        local enumIndex = table.find(self._enums, value)
        if enumIndex == nil then
            print(self._enums, value, (value :: Instance):GetAttribute("ZoneId"))
        end
        assert(enumIndex, `{value} Enum value not found in enum table`)
        self:Write(enumIndex - 1, "uint8")
        return
    elseif valueType == "vector3" then
        self:Write((value :: Vector3).X / 2048, "float16")
        self:Write((value :: Vector3).Y / 2048, "float16")
        self:Write((value :: Vector3).Z / 2048, "float16")
        return
    elseif valueType == "cframe" then
        local pos = (value :: CFrame).Position
        self:Write(pos, "vector3")
        local components = { (value :: CFrame):GetComponents() }
        for i = 4, 12 do
            self:Write((components[i] + 1) / 2, "float8")
        end
        return
    end

    local bitCount = typeMap[valueType]
    assert(bitCount, "Unsupported type: " .. tostring(valueType))

    if valueType == "boolean" then
        value = value and 1 or 0
    elseif valueType == "float8" then
        value = math.floor(math.clamp(value :: number, 0, 1) * 255 + 0.5)
    elseif valueType == "float16" then
        value = math.floor(math.clamp(value :: number, 0, 1) * 65535 + 0.5)
    elseif valueType == "float32" then
        value = math.floor(math.clamp(value :: number, 0, 1) * 4294967295 + 0.5)
    elseif valueType == "double" then
        local scaled = math.floor((value :: number) * 1e6 + 0.5)
        local low = bit.band(scaled, 0xFFFFFFFF)
        local high = bit.rshift(scaled, 32)
        self:Write(low, "uint32")
        self:Write(high, "uint32")
        return
    elseif valueType == "double128" then
        local scaled = math.floor((value :: number) * 1e12 + 0.5)
        local parts = {
            bit.band(scaled, 0xFFFFFFFF),
            bit.band(bit.rshift(scaled, 32), 0xFFFFFFFF),
            bit.band(bit.rshift(scaled, 64), 0xFFFFFFFF),
            bit.rshift(scaled, 96)
        }
        for _, part in ipairs(parts) do
            self:Write(part, "uint32")
        end
        return
    elseif valueType:find("int") then
        local max = 2 ^ (bitCount - 1) - 1
        local min = -2 ^ (bitCount - 1)
        assert((value :: number) >= min and (value :: number) <= max, "Int value out of range")
        value = (value :: number) < 0 and (2 ^ bitCount + (value :: number)) or value
    else
        local max = 2 ^ bitCount - 1
        assert((value :: number) >= 0 and (value :: number) <= max, "UInt value out of range")
    end

    local remaining = bitCount
    while remaining > 0 do
        self:_ensureWord()
        local index = #self._bits
        local available = 32 - self._pos
        local toWrite = math.min(remaining, available)
        local mask = bit.band(value :: number, 2 ^ toWrite - 1)
        self._bits[index] = bit.bor(self._bits[index], bit.lshift(mask, self._pos))
        value = bit.rshift(value :: number, toWrite)
        self._pos += toWrite
        remaining -= toWrite
    end
end

function PacketSerializer.Read(self: typeof(PacketSerializer.new()), valueType: SerialTypes): unknown
    if valueType == "string" then
        local index = self:Read("uint8") :: number
        return self._strings[index] or ""
    elseif valueType == "enum" then
        local enumIndex = (self:Read("uint8") :: number) + 1
        return self._enums[enumIndex]
    elseif valueType == "vector3" then
        local x = (self:Read("float16") :: number) * 2048
        local y = (self:Read("float16") :: number) * 2048
        local z = (self:Read("float16") :: number) * 2048
        return Vector3.new(x, y, z)
    elseif valueType == "cframe" then
        local pos = self:Read("vector3") :: Vector3
        local comps = {}
        for i = 1, 9 do
            comps[i] = ((self:Read("float8") :: number) * 2) - 1
        end
        return CFrame.new(pos.X, pos.Y, pos.Z, table.unpack(comps))
    end

    local bitCount = typeMap[valueType]
    assert(bitCount, "Unsupported type: " .. tostring(valueType))

    if valueType == "double" then
        local low = self:Read("uint32") :: number
        local high = self:Read("uint32") :: number
        local full = high * 2 ^ 32 + low
        return full / 1e6
    elseif valueType == "double128" then
        local parts = {
            self:Read("uint32"),
            self:Read("uint32"),
            self:Read("uint32"),
            self:Read("uint32")
        } :: { number }
        local full = parts[1] + parts[2] * 2 ^ 32 + parts[3] * 2 ^ 64 + parts[4] * 2 ^ 96
        return full / 1e12
    end

    local result = 0
    local shift = 0
    local remaining = bitCount

    while remaining > 0 do
        local index = 1
        local word = self._bits[index]
        local toRead = math.min(remaining, 32 - self._pos)
        local mask = bit.band(bit.rshift(word, self._pos), 2 ^ toRead - 1)
        result = bit.bor(result, bit.lshift(mask, shift))
        self._pos += toRead
        shift += toRead
        remaining -= toRead

        if self._pos >= 32 then
            table.remove(self._bits, 1)
            self._pos = 0
        end
    end

    if valueType == "boolean" then
        return result == 1
    elseif valueType == "float8" then
        return result / 255
    elseif valueType == "float16" then
        return result / 65535
    elseif valueType == "float32" then
        return result / 4294967295
    elseif valueType:find("int") then
        local maxUnsigned = 2 ^ bitCount
        local maxSigned = 2 ^ (bitCount - 1)
        if result >= maxSigned then
            return result - maxUnsigned
        else
            return result
        end
    else
        return result
    end
end

function PacketSerializer:Get()
    return self._bits, self._strings
end

function PacketSerializer:Set(packedBits, stringTable)
    self._bits = packedBits
    self._pos = 0
    self._strings = stringTable or {}
end

return PacketSerializer
