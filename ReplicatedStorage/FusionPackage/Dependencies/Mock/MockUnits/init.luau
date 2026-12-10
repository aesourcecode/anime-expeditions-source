local output = {}

for _, child in script:GetChildren() do
    if child:IsA("ModuleScript") then
        local success, result = pcall(require, child)
        if success and result then
            result.Object = child
            output[child.Name] = result
        end
    else
        output[child.Name] = child
    end
end

return output
