--!nonstrict
local Fusion = require("@packages/Fusion")

local function deepEqual(a: any, b: any, seen: { [{}]: {} }?): boolean
    if a == b then
        return true
    end

    if typeof(a) ~= typeof(b) then
        return false
    end

    if typeof(a) ~= "table" then
        return false
    end

    local seen = seen or {}
    local seenB = seen[a]
    if seenB ~= nil then
        return seenB == b
    end
    seen[a] = b

    for k, av in pairs(a) do
        if not deepEqual(av, b[k], seen) then
            return false
        end
    end

    for k in pairs(b) do
        if a[k] == nil then
            return false
        end
    end

    return true
end

local function deepClone(src: any, seen: { [{}]: {} }?): any
    if typeof(src) ~= "table" then
        return src
    end

    local seen = seen or {}
    local existing = seen[src]
    if existing ~= nil then
        return existing
    end

    local copy = table.create(#src)
    seen[src] = copy

    for k, v in pairs(src) do
        copy[deepClone(k, seen)] = deepClone(v, seen)
    end

    return copy
end

return function(scope: Fusion.Scope, input: Fusion.UsedAs<any>): Fusion.Computed<any>
    local lastInput

    return scope:Computed(function(use, scope: typeof(scope))
        local input = use(input)

        if type(input) == "table" then
            if type(lastInput) == "table" then
                local isEqual = deepEqual(input, lastInput)
                if isEqual then
                    return lastInput
                end
            end
            lastInput = table.freeze(deepClone(input))
        else
            lastInput = input
        end
        return lastInput
    end)
    -- return input
end
