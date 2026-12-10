local data = {}

local function reconstruct(sheetId: string)
    local SheetDumps = script:FindFirstChild("SheetDumps")
    local parts = {}

    if SheetDumps then
        for _, child in script.SheetDumps:GetChildren() do
            if string.find(child.Name, "^" .. sheetId .. "_") then
                local index = tonumber(string.match(child.Name, "_(%d+)$"))
                if index then
                    parts[index] = child.Value
                end
            end
        end
    end
    return table.concat(parts)
end

if script:FindFirstChild("SheetDumps") then
    for _, holder in script.SheetDumps:GetChildren() do
        local sheetId = string.gsub(holder.Name, "_%d+$", "")
        data[sheetId] = reconstruct(sheetId)
    end
end

return data
