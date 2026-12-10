local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local ClientData = require(FusionPackage.ClientData)
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local ImportBatcher = require(FusionPackage.Utils.ImportBatcher)
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local Shared = require(FusionPackage.Shared)
local activeReplicas = {}

local importBatcher = ImportBatcher.new({
    Interval = 1 / 10,
    MaxStateDepth = 1,
    Label = "EventData",

    Set = Dependencies.SetEventData,
    SetPath = Dependencies.SetEventDataPath
})

-- One metadata catalog, updated only when event configuration changes.
ReplicaClient.OnNew("EventInfo", function(replica: ReplicaClient.Replica)
    ImportBatcher.TrackRootReplica(replica, {
        MaxStateDepth = 1,
        Label = "EventInfo",

        Set = Dependencies.SetEventInfo,
        SetPath = Dependencies.SetEventInfoPath
    })
end)

ReplicaClient.OnNew("EventData", function(replica: ReplicaClient.Replica)
    local eventName = replica.Data.EventName
    if not eventName then
        return
    end

    ClientData.Events:Set(eventName, replica)
    activeReplicas[eventName] = replica
    replica.Maid:Add(function()
        activeReplicas[eventName] = nil
    end)

    importBatcher:TrackReplica(eventName, replica)
end)

local function fireEventReplica(eventId: string, ...)
    local replica = activeReplicas[eventId]
    if not replica then
        warn(`Event {eventId} has no active replica!`)
        return
    end

    replica:FireServer(...)
end
Shared.Scope:BindAction("FireEventReplica", fireEventReplica)

local function requestEventReplica(scope, eventId: string, ...)
    local replica = activeReplicas[eventId]
    if not replica then
        warn(`Event {eventId} has no active replica!`)
        return
    end

    return Actions.RequestNode(scope, `EVENT_NODE_{replica.Id}`, ...)
end
Shared.Scope:BindAction("RequestEventReplica", requestEventReplica)
