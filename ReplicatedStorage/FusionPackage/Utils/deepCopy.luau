local function deepCopy(tbl: { any })
    local tCopy = table.clone(tbl)
    for k, v in tCopy do
        if type(v) == "table" then
            tCopy[k] = deepCopy(v)
        end
    end
    return tCopy
end

return deepCopy
