local output = {}

for _, categoryModule in script:GetChildren() do
    local success, shopData = pcall(require, categoryModule)
    if not success then
        warn(shopData)
        return
    end

    output[categoryModule.Name] = shopData
end

return output
