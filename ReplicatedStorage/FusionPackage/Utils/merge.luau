local function merge<A, B>(base: A, toMerge: B): A & B
    local toMerge = toMerge or {}
    local base = base or {}

    if next(toMerge) ~= nil then
        local output = table.clone(base)

        for key, value in toMerge do
            output[key] = value
        end
        return output
    end
    return base
end

return merge
