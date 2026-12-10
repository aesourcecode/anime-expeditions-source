local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
const ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

Nodes.CLIENT_ENEMY_MODEL_LOADED:Connect(function(enemyModel: Model, replica: ReplicaClient.Replica)
    for _, module in script:GetChildren() do
        if not module:IsA("ModuleScript") then
            continue
        end

        local success, result = pcall(require, module)
        if not success then
            warn(result)
            continue
        end
        task.spawn(result, enemyModel, replica, {})
    end
end)

Nodes.CLIENT_SUMMON_MODEL_LOADED:Connect(function(enemyModel: Model, replica: ReplicaClient.Replica)
    for _, module in script:GetChildren() do
        if not module:IsA("ModuleScript") then
            continue
        end

        local success, result = pcall(require, module)
        if not success then
            warn(result)
            continue
        end
        task.spawn(result, enemyModel, replica, { IsSummon = true })
    end
end)

Nodes.GET_ENEMY_EFFECT:Connect(function(effectName: string)
    if not effectName or not script:FindFirstChild(effectName) then
        return
    end
    return require(script[effectName])
end)
