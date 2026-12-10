local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local ClientData = require(FusionPackage.ClientData)
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local trackedCleanups: { [ReplicaClient.Replica]: () -> () } = {}

Nodes.CLIENT_ENEMY_MODEL_LOADED:Connect(function(enemyModel: Model, replica: ReplicaClient.Replica)
    local previousCleanup = trackedCleanups[replica]
    if previousCleanup then
        previousCleanup()
    end

    local cleanup = ClientData.Enemies:Set(enemyModel, replica)
    trackedCleanups[replica] = cleanup

    replica.Maid:Add(function()
        if trackedCleanups[replica] == cleanup then
            trackedCleanups[replica] = nil
        end
    end)
end)
