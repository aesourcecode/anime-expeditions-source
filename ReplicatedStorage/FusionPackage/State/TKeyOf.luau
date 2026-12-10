--[[
    Similar to KeyOf, but accepts a table of keys + optional fallback parameter
]]

--!nonstrict
local Fusion = require("@packages/Fusion")

local AllowedTypes = {
    table = true,
    Enum = true,
    EnumItem = true,
    Color3 = true,
    ColorSequence = true,
    ColorSequenceKeypoint = true,
    Vector2 = true,
    Vector3 = true,
    CFrame = true,
    UDim2 = true,
    NumberRange = true,
    Rect = true
}

local function getFallbackValue(use, fallbackValues: { Fusion.UsedAs<any> })
    for _, value in fallbackValues do
        const resolvedValue = use(value)
        if resolvedValue ~= nil then
            return resolvedValue
        end
    end
    return nil
end

-- Each key indexes a different nested value, not necessarily a key of the root.
return function(scope: Fusion.Scope, input: unknown, keys: { unknown }, ...: Fusion.UsedAs<any>?): Fusion.Computed<any>?
    if typeof(keys) ~= "table" then
        keys = { keys }
    end

    local keyCount = #keys
    local fallbackValues = { ... }

    if keyCount <= 1 then
        local key = keys[1]
        if key == nil then
            if #fallbackValues <= 1 then
                return ...
            end
            return scope:Computed(function(use)
                return getFallbackValue(use, fallbackValues)
            end)
        end

        return scope:Computed(function(use, scope: typeof(scope))
            local input = use(input)
            local inputType = typeof(input)

            if not AllowedTypes[inputType] then
                return getFallbackValue(use, fallbackValues)
            end

            local key = use(key)
            if key ~= nil then
                local output = use(input[key])
                if output ~= nil then
                    return use(input[key])
                end
            end
            return getFallbackValue(use, fallbackValues)
        end)
    end

    return scope:Computed(function(use, scope: typeof(scope))
        local input = use(input)
        local output = input

        for _, key in keys do
            const resolvedKey = use(key)
            local outputType = typeof(output)

            if AllowedTypes[outputType] then
                output = use(output[resolvedKey])
            else
                output = nil
            end

            if output == nil then
                break
            end
        end

        if output ~= nil then
            return output
        end
        return getFallbackValue(use, fallbackValues)
    end)
end
