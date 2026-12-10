local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

Nodes.CLIENT_ENEMY_MODEL_LOADED:Connect(function(enemyModel: Model, replica: ReplicaClient.Replica)
    replica.OnClientEvent:Connect(function(action: string, effectName: string, params: {})
        if action ~= "vfx" then
            return
        end
        if not script:FindFirstChild(effectName) then
            warn(`Effect {effectName} not found!`)
            return
        end

        local effect = require(script:FindFirstChild(effectName))
        effect(enemyModel, replica, params)
    end)
end)
