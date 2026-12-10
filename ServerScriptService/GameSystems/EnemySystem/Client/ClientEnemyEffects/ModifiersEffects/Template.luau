local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Template = {}

function Template.Add(model: Model, replica: ReplicaClient.Replica) end

function Template.Remove(model: Model, replica: ReplicaClient.Replica) end

return Template
