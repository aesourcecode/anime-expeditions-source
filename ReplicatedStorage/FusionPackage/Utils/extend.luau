local function extend<T, E>(target: { T }, extension: { E }): { T } & { E }
    local tbl = table.clone(target) :: { any }
    for _, v in extension do
        table.insert(tbl, v)
    end
    return tbl
end

return extend
