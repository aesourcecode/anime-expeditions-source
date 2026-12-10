local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local replicas = {}

ReplicaClient.OnNew("CalendarData", function(replica: ReplicaClient.Replica)
    local calendarKey = replica.Data.CalendarKey

    replicas[calendarKey] = replica

    replica.Maid:Add(Nodes.HOOK_REPLICA_TO_STATE_KEY:InvokeSelf(replica, Dependencies.CalendarData, calendarKey))
    replica.Maid:Add(function()
        replicas[calendarKey] = nil
    end)
end)
