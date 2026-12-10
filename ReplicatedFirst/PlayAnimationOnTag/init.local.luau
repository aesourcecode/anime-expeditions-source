for _, module in script:GetChildren() do
    if not module:IsA("ModuleScript") then
        continue
    end
    local success, result = pcall(require, module)

    if not success then
        warn(result)
        continue
    end

    if typeof(result) == "table" and result.Initialize then
        task.spawn(result.Initialize)
    elseif typeof(result) == "function" then
        task.spawn(result)
    else
        warn("Undefined type of result for module:", module.Name)
    end
end
