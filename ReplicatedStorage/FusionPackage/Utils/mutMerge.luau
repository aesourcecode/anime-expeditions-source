local function merge<A, B>(base: A, toMerge: B): A & B
    local output = base or {}
    for key, value in toMerge or {} do
        output[key] = value
    end
    return output
end

return merge
