-- A data parser, never loadstring/require. Accepts the serializer's output and ordinary
-- return-table presets using these constructors. Code is not executed.
local constructors: { [string]: any } = {
    ["Vector2.new"] = Vector2.new,
    ["UDim2.new"] = UDim2.new,
    ["UDim2.fromScale"] = UDim2.fromScale,
    ["UDim2.fromOffset"] = UDim2.fromOffset,
    ["Color3.new"] = Color3.new,
    ["Color3.fromRGB"] = Color3.fromRGB,
    ["Color3.fromHSV"] = Color3.fromHSV,
    ["NumberRange.new"] = NumberRange.new,
    ["NumberSequence.new"] = NumberSequence.new,
    ["NumberSequenceKeypoint.new"] = NumberSequenceKeypoint.new,
    ["ColorSequence.new"] = ColorSequence.new,
    ["ColorSequenceKeypoint.new"] = ColorSequenceKeypoint.new
}
return function(source: string): any
    assert(type(source) == "string" and #source <= 500000, "Preset source must be at most 500 KB")
    local pos, nodes = 1, 0
    local function fail(message: string): never
        error(message .. " at character " .. pos, 0)
    end
    local function skip()
        while pos <= #source do
            local c = source:sub(pos, pos)
            if c:match("%s") then
                pos += 1
            elseif source:sub(pos, pos + 1) == "--" then
                if source:sub(pos + 2, pos + 3) == "[[" then
                    local ending = source:find("]]", pos + 4, true)
                    if not ending then
                        fail("Unclosed comment")
                        return
                    end
                    pos = ending + 2
                else
                    pos = source:find("\n", pos + 2, true) or (#source + 1)
                end
            else
                break
            end
        end
    end
    local function take(token: string): boolean
        skip()
        if source:sub(pos, pos + #token - 1) == token then
            pos += #token
            return true
        end
        return false
    end
    local function expect(token: string): ()
        if not take(token) then
            fail("Expected " .. token)
        end
    end
    local function identifier(): string?
        skip()
        local s = source:sub(pos):match("^[%a_][%w_]*")
        if s then
            pos += #s
        end
        return s
    end
    local function quoted(): string
        local quote = source:sub(pos, pos)
        pos += 1
        local out = {}
        while pos <= #source do
            local c = source:sub(pos, pos)
            pos += 1
            if c == quote then
                return table.concat(out)
            end
            if c == "\\" then
                local escaped = source:sub(pos, pos)
                pos += 1
                local map: { [string]: string } = {
                    n = "\n",
                    r = "\r",
                    t = "\t",
                    a = "\a",
                    b = "\b",
                    f = "\f",
                    v = "\v",
                    ["\\"] = "\\",
                    ['"'] = '"',
                    ["'"] = "'",
                    ["\n"] = "\n"
                }
                if map[escaped] then
                    c = map[escaped]
                elseif escaped:match("%d") then
                    local digits = escaped
                    for _ = 1, 2 do
                        local d = source:sub(pos, pos)
                        if not d:match("%d") then
                            break
                        end
                        digits ..= d
                        pos += 1
                    end
                    local n = tonumber(digits) :: number
                    if n > 255 then
                        fail("Invalid byte escape")
                    end
                    c = string.char(n)
                elseif escaped == "x" then
                    local hex = source:sub(pos, pos + 1)
                    if not hex:match("^%x%x$") then
                        fail("Invalid hex escape")
                    end
                    c = string.char(tonumber(hex, 16) :: number)
                    pos += 2
                elseif escaped == "z" then
                    while source:sub(pos, pos):match("%s") do
                        pos += 1
                    end
                    c = ""
                else
                    fail("Unsupported string escape")
                end
            end
            out[#out + 1] = c
        end
        return fail("Unclosed string")
    end
    local value: (number) -> unknown
    value = function(depth: number): unknown
        nodes += 1
        assert(depth < 40 and nodes < 50000, "Preset is too deeply nested or too large")
        skip()
        local c = source:sub(pos, pos)
        if c == '"' or c == "'" then
            return quoted()
        end
        if take("{") then
            local result, index = {}, 1
            while not take("}") do
                local key, item
                if take("[") then
                    key = value(depth + 1)
                    expect("]")
                    expect("=")
                    item = value(depth + 1)
                else
                    local saved = pos
                    local name = identifier()
                    if name and take("=") then
                        key = name
                        item = value(depth + 1)
                    else
                        pos = saved
                        key = index
                        index += 1
                        item = value(depth + 1)
                    end
                end
                assert(type(key) == "string" or type(key) == "number", "Table keys must be strings or numbers")
                assert(result[key] == nil, "Duplicate table key " .. tostring(key))
                result[key] = item
                if take("}") then
                    break
                end
                if not take(",") and not take(";") then
                    fail("Expected comma or }")
                end
            end
            return result
        end
        if c:match("[%d+%.%-]") then
            local tail = source:sub(pos)
            local n = tail:match("^[+-]?%d*%.?%d+[eE][+-]?%d+")
                or tail:match("^[+-]?%d+%.?%d*")
                or tail:match("^[+-]?%.%d+")
            if not n then
                return fail("Invalid number")
            end
            pos += #n
            local parsed = tonumber(n)
            assert(parsed and parsed == parsed and math.abs(parsed) < math.huge, "Number must be finite")
            return parsed
        end
        local name = identifier()
        if not name then
            return fail("Expected a data value")
        end
        if name == "true" then
            return true
        elseif name == "false" then
            return false
        elseif name == "nil" then
            return nil
        end
        local constructorName: string = name
        while take(".") do
            local part = identifier()
            if not part then
                return fail("Expected constructor name")
            end
            constructorName ..= "." .. part
        end
        if constructorName == "Vector2.zero" then
            return Vector2.zero
        end
        local constructor = constructors[constructorName]
        if not constructor then
            fail("Unsupported expression " .. constructorName .. "; import a return-table preset")
        end
        expect("(")
        local args = {}
        if not take(")") then
            repeat
                args[#args + 1] = value(depth + 1)
            until not take(",")
            expect(")")
        end
        return constructor(table.unpack(args))
    end
    skip()
    local saved = pos
    if identifier() ~= "return" then
        pos = saved
    end
    local result = value(0)
    take(";")
    skip()
    if pos <= #source then
        fail("Unexpected trailing code")
    end
    return result
end
