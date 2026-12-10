-- Wire format shared by EnemySystem.EnemyStream (server) and
-- EnemySystem.Client.ClientEnemyStream (client).
--
-- Fields packet: u8 version, then per replica: u32 id, u8 present mask, u8 wide mask,
-- then one value per present field in FIELDS order (u32, or f64 if wide). Indicators
-- packet: u8 version, then per indicator: u32 id, u8 type length (NIL_TYPE for nil, plus
-- WIDE_FLAG when the amount is f64), type bytes, amount.

local VERSION = 1
local FIELD_HEADER_SIZE = 6
local INDICATOR_HEADER_SIZE = 5
local U32_LIMIT = 2 ^ 32
local MAX_TYPE_LENGTH = 0x7E
local NIL_TYPE = 0x7F
local WIDE_FLAG = 0x80

local FIELDS = { "Health", "Shield", "DecayedHealth", "Overhealth", "MaxOverhealth", "Damage" }

local FIELD_BITS: { number } = {}
local BIT_BY_FIELD: { [string]: number } = {}
for index, field in FIELDS do
    local bit = bit32.lshift(1, index - 1)
    FIELD_BITS[index] = bit
    BIT_BY_FIELD[field] = bit
end

local EnemyStreamCodec = {
    Fields = FIELDS,
    BitByField = BIT_BY_FIELD
}

local scratch = buffer.create(4096)

local function reserve(size: number)
    local capacity = buffer.len(scratch)
    if size <= capacity then
        return
    end
    while capacity < size do
        capacity *= 2
    end
    local grown = buffer.create(capacity)
    buffer.copy(grown, 0, scratch)
    scratch = grown
end

local function isCompact(value: number): boolean
    return value >= 0 and value < U32_LIMIT and value % 1 == 0
end

local function finish(size: number): buffer?
    if size <= 1 then
        return nil
    end
    local packet = buffer.create(size)
    buffer.copy(packet, 0, scratch, 0, size)
    return packet
end

-- Packs the fields masks[i] selects from replicas[i].Data. Nil when nothing was written.
function EnemyStreamCodec.EncodeFields(replicas: { any }, masks: { number }): buffer?
    reserve(1 + #replicas * (FIELD_HEADER_SIZE + #FIELDS * 8))
    buffer.writeu8(scratch, 0, VERSION)
    local cursor = 1

    for index, replica in replicas do
        local data = replica.Data
        local mask = masks[index]
        local start = cursor
        local present, wide = 0, 0
        cursor += FIELD_HEADER_SIZE

        for fieldIndex, field in FIELDS do
            local bit = FIELD_BITS[fieldIndex]
            if not bit32.btest(mask, bit) then
                continue
            end
            local value = data[field]
            if type(value) ~= "number" then
                continue
            end
            present = bit32.bor(present, bit)
            if isCompact(value) then
                buffer.writeu32(scratch, cursor, value)
                cursor += 4
            else
                wide = bit32.bor(wide, bit)
                buffer.writef64(scratch, cursor, value)
                cursor += 8
            end
        end

        if present == 0 then
            cursor = start
        else
            buffer.writeu32(scratch, start, replica.Id)
            buffer.writeu8(scratch, start + 4, present)
            buffer.writeu8(scratch, start + 5, wide)
        end
    end

    return finish(cursor)
end

-- Calls apply(id, field, value) for every value in a fields packet.
function EnemyStreamCodec.DecodeFields(packet: buffer, apply: (number, string, number) -> ())
    local size = buffer.len(packet)
    if size < 1 or buffer.readu8(packet, 0) ~= VERSION then
        return
    end
    local cursor = 1

    while cursor + FIELD_HEADER_SIZE <= size do
        local id = buffer.readu32(packet, cursor)
        local present = buffer.readu8(packet, cursor + 4)
        local wide = buffer.readu8(packet, cursor + 5)
        cursor += FIELD_HEADER_SIZE

        for fieldIndex, field in FIELDS do
            local bit = FIELD_BITS[fieldIndex]
            if not bit32.btest(present, bit) then
                continue
            end
            local value: number
            if bit32.btest(wide, bit) then
                if cursor + 8 > size then
                    return
                end
                value = buffer.readf64(packet, cursor)
                cursor += 8
            else
                if cursor + 4 > size then
                    return
                end
                value = buffer.readu32(packet, cursor)
                cursor += 4
            end
            apply(id, field, value)
        end
    end
end

-- Packs count damage indicators: ids[i] shows amounts[i] with type id types[i].
function EnemyStreamCodec.EncodeIndicators(
    ids: { number },
    types: { string? },
    amounts: { number },
    count: number
): buffer?
    reserve(1)
    buffer.writeu8(scratch, 0, VERSION)
    local cursor = 1

    for index = 1, count do
        local typeId = types[index]
        local amount = amounts[index]
        local typeLength = if typeId == nil then 0 else #typeId
        if typeLength > MAX_TYPE_LENGTH then
            continue
        end
        reserve(cursor + INDICATOR_HEADER_SIZE + typeLength + 8)

        local compact = isCompact(amount)
        local lengthByte = if typeId == nil then NIL_TYPE else typeLength
        if not compact then
            lengthByte = bit32.bor(lengthByte, WIDE_FLAG)
        end
        buffer.writeu32(scratch, cursor, ids[index])
        buffer.writeu8(scratch, cursor + 4, lengthByte)
        cursor += INDICATOR_HEADER_SIZE
        if typeId ~= nil and typeLength > 0 then
            buffer.writestring(scratch, cursor, typeId)
            cursor += typeLength
        end
        if compact then
            buffer.writeu32(scratch, cursor, amount)
            cursor += 4
        else
            buffer.writef64(scratch, cursor, amount)
            cursor += 8
        end
    end

    return finish(cursor)
end

-- Calls show(id, typeId, amount) for every indicator in an indicators packet.
function EnemyStreamCodec.DecodeIndicators(packet: buffer, show: (number, string?, number) -> ())
    local size = buffer.len(packet)
    if size < 1 or buffer.readu8(packet, 0) ~= VERSION then
        return
    end
    local cursor = 1

    while cursor + INDICATOR_HEADER_SIZE <= size do
        local id = buffer.readu32(packet, cursor)
        local lengthByte = buffer.readu8(packet, cursor + 4)
        cursor += INDICATOR_HEADER_SIZE

        local typeId: string? = nil
        local typeLength = bit32.band(lengthByte, NIL_TYPE)
        if typeLength ~= NIL_TYPE then
            if cursor + typeLength > size then
                return
            end
            typeId = buffer.readstring(packet, cursor, typeLength)
            cursor += typeLength
        end

        local amount: number
        if bit32.btest(lengthByte, WIDE_FLAG) then
            if cursor + 8 > size then
                return
            end
            amount = buffer.readf64(packet, cursor)
            cursor += 8
        else
            if cursor + 4 > size then
                return
            end
            amount = buffer.readu32(packet, cursor)
            cursor += 4
        end
        show(id, typeId, amount)
    end
end

return EnemyStreamCodec
