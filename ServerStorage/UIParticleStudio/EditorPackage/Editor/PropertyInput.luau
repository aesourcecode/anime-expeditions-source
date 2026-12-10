-- Numeric property syntax only, never evaluated as Luau. Accept Studio-style comma lists
-- and UDim braces, plus the displayed Min - Max range notation.
local P: any = {}
local hints = {
    range = "a number or Min - Max",
    vec2 = "X, Y",
    udim = "{Scale, Offset}",
    udim2 = "X, Y (scale up to 1; otherwise pixels), or {X Scale, X Offset}, {Y Scale, Y Offset}"
}
function P.Parse(kind: string, text: string): any
    assert(type(text) == "string" and #text <= 512, "Enter a short numeric value")
    local cursor = 1
    local function spaces()
        local _, last = text:find("^%s*", cursor)
        cursor = (last or cursor - 1) + 1
    end
    local function char()
        spaces()
        return text:sub(cursor, cursor)
    end
    local function number()
        spaces()
        local rest = text:sub(cursor)
        local token = rest:match("^[+-]?%d+%.?%d*") or rest:match("^[+-]?%.%d+")
        assert(token, "Expected a number; use " .. (hints[kind] or "comma-separated values"))
        cursor += #token
        if text:sub(cursor, cursor):lower() == "e" then
            local exponent = text:sub(cursor):match("^[eE][+-]?%d+")
            assert(exponent, "Incomplete exponent")
            token ..= exponent
            cursor += #exponent
        end
        local value = tonumber(token)
        assert(value and value == value and math.abs(value) < math.huge, "Values must be finite")
        return value
    end
    if kind == "range" then
        local low = number()
        local separator = char()
        if separator == "" then
            return low
        end
        assert(separator == "," or separator == "-", "Use Min - Max or Min, Max")
        cursor += 1
        local high = number()
        assert(char() == "", "Unexpected text after the range")
        assert(low <= high, "Min must not exceed Max")
        local range = NumberRange.new(low, high)
        assert(
            range.Min == range.Min and range.Max < math.huge and range.Min > -math.huge,
            "Range values are too large"
        )
        return if range.Min == range.Max then low else range
    end
    local values = {}
    local sequence
    sequence = function(close, depth)
        assert(depth <= 2, "Too many nested braces")
        while true do
            local c = char()
            assert(c ~= "" and c ~= close, "Missing numeric component")
            if c == "{" or c == "(" then
                cursor += 1
                sequence(if c == "{" then "}" else ")", depth + 1)
            else
                values[#values + 1] = number()
                assert(#values <= 4, "Too many components")
            end
            c = char()
            if close and c == close then
                cursor += 1
                return
            end
            if not close and c == "" then
                return
            end
            assert(c == ",", "Separate components with commas; use " .. (hints[kind] or "numeric values"))
            cursor += 1
        end
    end
    sequence(nil, 0)
    assert(char() == "", "Unexpected text after the value")
    if kind == "udim2" and #values == 2 then
        local x, y = values[1], values[2]
        values = {
            if math.abs(x) <= 1 then x else 0,
            if math.abs(x) > 1 then x else 0,
            if math.abs(y) <= 1 then y else 0,
            if math.abs(y) > 1 then y else 0
        }
    end
    local expected = if kind == "udim2" then 4 else 2
    assert(
        (kind == "vec2" or kind == "udim" or kind == "udim2") and #values == expected,
        "Use " .. (hints[kind] or "a supported property type")
    )
    if kind == "vec2" then
        return Vector2.new(values[1], values[2])
    end
    for index = 2, expected, 2 do
        assert(math.abs(values[index]) < 2147483648, "Pixel offsets are too large")
    end
    return if kind == "udim"
        then UDim.new(values[1], values[2])
        else UDim2.new(values[1], values[2], values[3], values[4])
end
function P.Format(kind: string, value, formatNumber): string
    if kind == "range" then
        if typeof(value) == "NumberRange" then
            return if value.Min == value.Max
                then formatNumber(value.Min)
                else formatNumber(value.Min) .. " - " .. formatNumber(value.Max)
        end
        return formatNumber(value)
    elseif kind == "vec2" then
        return formatNumber(value.X) .. ", " .. formatNumber(value.Y)
    elseif kind == "udim" then
        return "{" .. formatNumber(value.Scale) .. ", " .. formatNumber(value.Offset) .. "}"
    else
        return P.Format("udim", value.X, formatNumber) .. ", " .. P.Format("udim", value.Y, formatNumber)
    end
end
P.Hints = table.freeze(hints)
return P
