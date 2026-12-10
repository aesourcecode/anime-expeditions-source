local Handlers = {}

function Handlers.Get(itemName: string, itemInfo: {}): any
    local handlerName = itemInfo.UseHandler or itemName
    local module = script:FindFirstChild(handlerName)
    if not module or not module:IsA("ModuleScript") then
        return nil
    end
    return require(module)
end

return Handlers
