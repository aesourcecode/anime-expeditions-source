local DestroyQueue = require(script.Parent.DestroyQueue)
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

return function(enemyModel: Model, replica: ReplicaClient.Replica)
    DestroyQueue.Queue(enemyModel)
end
