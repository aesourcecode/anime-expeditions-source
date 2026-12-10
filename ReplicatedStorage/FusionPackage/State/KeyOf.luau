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
    UDim2 = true,
    NumberRange = true,
    Rect = true
}

local typeof = typeof

local function isStateObject(value: any): boolean
    return type(value) == "table" and value.type == "State"
end

local function resolveKey(keySource: any, use: Fusion.Use): any
    if isStateObject(keySource) then
        return use(keySource)
    end
    return keySource
end

local function indexAt(output: any, keySource: any, use: Fusion.Use): any
    if type(output) ~= "table" then
        if not AllowedTypes[typeof(output)] then
            return nil
        end
    end

    local key = resolveKey(keySource, use)
    if key == nil then
        return nil
    end

    return use(output[key])
end

return function(scope: Fusion.Scope, input: Fusion.UsedAs<{}>?, ...: Fusion.UsedAs<any>): Fusion.Computed<any>?
    local keys = { ... }
    local keyCount = #keys

    if keyCount == 0 then
        return nil
    end

    if keyCount == 1 then
        local key = keys[1]
        if key == nil then
            return nil
        end
        local keyIsState = isStateObject(key)

        return scope:Computed(function(use)
            if keyIsState then
                return indexAt(use(input), key, use)
            end
            local output = use(input)
            if type(output) ~= "table" and not AllowedTypes[typeof(output)] then
                return nil
            end
            return use(output[key])
        end)
    end

    if keyCount == 2 then
        local key1, key2 = keys[1], keys[2]
        local key1IsState = isStateObject(key1)
        local key2IsState = isStateObject(key2)
        return scope:Computed(function(use)
            local output
            if key1IsState then
                output = indexAt(use(input), key1, use)
            else
                output = use(input)
                if type(output) ~= "table" and not AllowedTypes[typeof(output)] then
                    return nil
                end
                output = use(output[key1])
            end
            if not output then
                return nil
            end
            if key2IsState then
                return indexAt(output, key2, use)
            end
            if type(output) ~= "table" and not AllowedTypes[typeof(output)] then
                return nil
            end
            return use(output[key2])
        end)
    end

    if keyCount == 3 then
        local key1, key2, key3 = keys[1], keys[2], keys[3]
        local key1IsState = isStateObject(key1)
        local key2IsState = isStateObject(key2)
        local key3IsState = isStateObject(key3)
        return scope:Computed(function(use)
            local output
            if key1IsState then
                output = indexAt(use(input), key1, use)
            else
                output = use(input)
                if type(output) ~= "table" and not AllowedTypes[typeof(output)] then
                    return nil
                end
                output = use(output[key1])
            end
            if not output then
                return nil
            end
            if key2IsState then
                output = indexAt(output, key2, use)
            else
                if type(output) ~= "table" and not AllowedTypes[typeof(output)] then
                    return nil
                end
                output = use(output[key2])
            end
            if not output then
                return nil
            end
            if key3IsState then
                return indexAt(output, key3, use)
            end
            if type(output) ~= "table" and not AllowedTypes[typeof(output)] then
                return nil
            end
            return use(output[key3])
        end)
    end

    if keyCount == 4 then
        local key1, key2, key3, key4 = keys[1], keys[2], keys[3], keys[4]
        local key1IsState = isStateObject(key1)
        local key2IsState = isStateObject(key2)
        local key3IsState = isStateObject(key3)
        local key4IsState = isStateObject(key4)
        return scope:Computed(function(use)
            local output
            if key1IsState then
                output = indexAt(use(input), key1, use)
            else
                output = use(input)
                if type(output) ~= "table" and not AllowedTypes[typeof(output)] then
                    return nil
                end
                output = use(output[key1])
            end
            if not output then
                return nil
            end
            if key2IsState then
                output = indexAt(output, key2, use)
            else
                if type(output) ~= "table" and not AllowedTypes[typeof(output)] then
                    return nil
                end
                output = use(output[key2])
            end
            if not output then
                return nil
            end
            if key3IsState then
                output = indexAt(output, key3, use)
            else
                if type(output) ~= "table" and not AllowedTypes[typeof(output)] then
                    return nil
                end
                output = use(output[key3])
            end
            if not output then
                return nil
            end
            if key4IsState then
                return indexAt(output, key4, use)
            end
            if type(output) ~= "table" and not AllowedTypes[typeof(output)] then
                return nil
            end
            return use(output[key4])
        end)
    end

    return scope:Computed(function(use)
        local output = use(input)

        for index = 1, keyCount do
            output = indexAt(output, keys[index], use)
            if not output then
                break
            end
        end

        return output
    end)
end
