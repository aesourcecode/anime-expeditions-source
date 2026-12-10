local module = {}

for _, handler in script:GetChildren() do
    local success, result = pcall(require, handler)
    if not success then
        warn(result)
        continue
    end

    module[handler.Name] = result
end

return module
