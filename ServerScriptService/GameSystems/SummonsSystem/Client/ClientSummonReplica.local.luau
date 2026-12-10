local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local ClientData = require(FusionPackage:WaitForChild("ClientData"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

-- Replicas stay raw. Visible health bars own the fields they subscribe to.
Nodes.CLIENT_SUMMON_MODEL_LOADED:Connect(function(summonModel: Model, replica: ReplicaClient.Replica)
    ClientData.Summons:Set(summonModel, replica)
end)
