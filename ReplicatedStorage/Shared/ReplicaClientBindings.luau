--[[

ReplicaClientBindings

Connects the local replica client package to the game's outbound argument sanitizer.

--]]

const ArgumentGuard = require("../Nodes/ArgumentGuard")
const ReplicaClient = require("@packages/ReplicaClient")

export type Replica = ReplicaClient.Replica

ReplicaClient.configure({ SanitizeArguments = ArgumentGuard.Sanitize })

return ReplicaClient
