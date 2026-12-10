-- Data-only Luau export for the editor. Does not run or evaluate generated code. Call
-- with the raw config / Fusion.peek(configState), never the Fusion state.
local function numberLiteral(value: number): string
    assert(value == value and math.abs(value) < math.huge, "Cannot export a non-finite number")
    local literal = string.format("%.17g", value)
    local short = tostring(value)
    return if tonumber(short) == value and #short < #literal then short else literal
end

local floatScratch = buffer.create(4)
local function floatNumberLiteral(value: number): string
    local literal = numberLiteral(value)
    -- Shorten only when the constructor will recover exactly the same stored value. This
    -- removes tails such as 0.41999998688697815 without rounding precise imported/typed
    -- values to the mouse drag increment.
    local short = tostring(value)
    if tonumber(short) == value and #short < #literal then
        literal = short
    end
    buffer.writef32(floatScratch, 0, value)
    if buffer.readf32(floatScratch, 0) ~= value then
        return literal
    end
    for digits = 1, 9 do
        local candidate = string.format("%." .. digits .. "g", value)
        if #candidate >= #literal then
            continue
        end
        local number = tonumber(candidate)
        if number then
            buffer.writef32(floatScratch, 0, number)
            if buffer.readf32(floatScratch, 0) == value then
                return candidate
            end
        end
    end
    return literal
end

local function serialize(config: unknown): string
    local visiting: { [unknown]: boolean } = {}
    local encode: (unknown, number) -> string
    encode = function(raw: unknown, depth: number): string
        local kind = typeof(raw)
        if kind == "number" then
            return numberLiteral(raw :: number)
        end
        if kind == "boolean" or kind == "nil" then
            return tostring(raw)
        end
        if kind == "string" then
            return string.format("%q", raw :: string)
        end
        if kind == "Vector2" then
            const value = raw :: Vector2
            return "Vector2.new(" .. floatNumberLiteral(value.X) .. ", " .. floatNumberLiteral(value.Y) .. ")"
        end
        if kind == "UDim2" then
            const value = raw :: UDim2
            return "UDim2.new("
                .. floatNumberLiteral(value.X.Scale)
                .. ", "
                .. numberLiteral(value.X.Offset)
                .. ", "
                .. floatNumberLiteral(value.Y.Scale)
                .. ", "
                .. numberLiteral(value.Y.Offset)
                .. ")"
        end
        if kind == "Color3" then
            const value = raw :: Color3
            return "Color3.new("
                .. floatNumberLiteral(value.R)
                .. ", "
                .. floatNumberLiteral(value.G)
                .. ", "
                .. floatNumberLiteral(value.B)
                .. ")"
        end
        if kind == "NumberRange" then
            const value = raw :: NumberRange
            return "NumberRange.new(" .. numberLiteral(value.Min) .. ", " .. numberLiteral(value.Max) .. ")"
        end
        local indent, childIndent = string.rep("\t", depth), string.rep("\t", depth + 1)
        if kind == "NumberSequence" or kind == "ColorSequence" then
            local parts = { kind .. ".new({" }
            for _, rawKey in (raw :: NumberSequence | ColorSequence).Keypoints :: { unknown } do
                local args
                if kind == "NumberSequence" then
                    const key = rawKey :: NumberSequenceKeypoint
                    args = floatNumberLiteral(key.Time)
                        .. ", "
                        .. floatNumberLiteral(key.Value)
                        .. ", "
                        .. floatNumberLiteral(key.Envelope)
                else
                    const key = rawKey :: ColorSequenceKeypoint
                    args = floatNumberLiteral(key.Time) .. ", " .. encode(key.Value, depth + 1)
                end
                parts[#parts + 1] = childIndent .. kind .. "Keypoint.new(" .. args .. "),"
            end
            parts[#parts + 1] = indent .. "})"
            return table.concat(parts, "\n")
        end
        assert(kind == "table", "Cannot export " .. kind .. "; config must contain only supported data")
        const value = raw :: { [unknown]: unknown }
        assert(getmetatable(value) == nil, "Cannot export state objects or tables with metatables")
        assert(not visiting[value], "Cannot export a cyclic table")
        visiting[value] = true
        local keys = {}
        for key in value do
            assert(type(key) == "string" or type(key) == "number", "Table keys must be strings or numbers")
            keys[#keys + 1] = key
        end
        table.sort(keys, function(a: string | number, b: string | number)
            if type(a) ~= type(b) then
                return type(a) == "number"
            end
            return if type(a) == "number" then a < (b :: number) else a < (b :: string)
        end)
        local parts = { "{" }
        for _, key in keys do
            parts[#parts + 1] = childIndent
                .. "["
                .. encode(key, depth + 1)
                .. "] = "
                .. encode(value[key], depth + 1)
                .. ","
        end
        parts[#parts + 1] = indent .. "}"
        visiting[value] = nil
        return table.concat(parts, "\n")
    end
    return "return " .. encode(config, 0) .. "\n"
end

return serialize
