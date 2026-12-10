local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

-- Don't remove this module. Ok?

local replicas = {}

Nodes.GET_REPLICA_FROM_UNIT_MODEL:Connect(function(unitModel: Model)
    return replicas[unitModel]
end)

Nodes.GET_ALL_UNIT_MODELS:Connect(function()
    local output = {}
    for model in replicas do
        table.insert(output, model)
    end
    return output
end)

Nodes.GET_ID_FROM_UNIT_MODEL:Connect(function(unitModel: Model)
    local replica = replicas[unitModel]
    if replica then
        return tostring(replica.Id)
    end
end)

Nodes.GET_UNIT_MODEL_FROM_ID:Connect(function(gameUnitId: string)
    for unitModel, replica in replicas do
        if tostring(replica.Id) == gameUnitId then
            return unitModel
        end
    end
end)

return replicas
