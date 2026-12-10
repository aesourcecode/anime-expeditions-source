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

return deepEqual
