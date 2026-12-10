local function mergeMeta<A, B>(base: A, toMerge: B): A & B
    local output = table.clone(base or {})
    for key, value in toMerge or {} do
        output[key] = value
    end
    local metatable = getmetatable(base)
    if metatable then
        setmetatable(output, metatable)
    end
    return output
end

return mergeMeta
