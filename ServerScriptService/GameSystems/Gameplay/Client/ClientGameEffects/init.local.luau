local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
const ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

Nodes.GAME_REPLICA_LOADED:Connect(function(replica: ReplicaClient.Replica)
    for _, module in script:GetChildren() do
        if not module:IsA("ModuleScript") then
            continue
        end

        local success, result = pcall(require, module)
        if not success then
            warn(result)
            continue
        end
        task.spawn(result, replica)
    end
end)
