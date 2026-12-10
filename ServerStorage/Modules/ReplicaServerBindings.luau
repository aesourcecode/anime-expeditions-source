--[[

ReplicaServerBindings

Installs the game's remote validation and exploit reporting before replica consumers
receive the server package.

--]]

const ArgumentGuard = require("../../ReplicatedStorage/Nodes/ArgumentGuard")
const ExploitReporter = require("../../ServerScriptService/SharedSystems/RemoteGuardSystem/ExploitReporter")
const ReplicaServer = require("@serverpackages/ReplicaServer")

export type Replica = ReplicaServer.Replica

ReplicaServer.configure({
    CheckArguments = ArgumentGuard.Check,
    ReportViolation = ExploitReporter.Report
})

return ReplicaServer
