local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage.Dependencies)
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local activeReplicas = {}
local currentPartyReplica
local cleanupHook

local function getCurrentPartyDataReplica()
    return currentPartyReplica
end

local function isPlayerInParty(replica: ReplicaClient.Replica): boolean
    local players = replica.Data.Players or {}
    return table.find(players, Players.LocalPlayer) ~= nil
end

local function setCurrentPartyReplica(replica: ReplicaClient.Replica)
    if cleanupHook then
        cleanupHook()
        cleanupHook = nil
    end

    currentPartyReplica = replica
    cleanupHook = Nodes.HOOK_REPLICA_TO_STATE:InvokeSelf(replica, Dependencies.PartyData)
    Nodes.CLIENT_ACTIVE_PARTY_REPLICA_RECEIVED:FireSelf(currentPartyReplica)
end

local function clearCurrentPartyReplica(replica: ReplicaClient.Replica)
    if currentPartyReplica ~= replica then
        return
    end

    currentPartyReplica = nil
    Nodes.CLIENT_PARTY_REPLICA_CLEARED:FireSelf()

    if cleanupHook then
        cleanupHook()
        cleanupHook = nil
    end
end

local function waitForCurrentPartyReplica()
    if not currentPartyReplica then
        Nodes.CLIENT_ACTIVE_PARTY_REPLICA_RECEIVED:GetSignal():Wait()
    end
    return currentPartyReplica
end

local function waitForPartyReplicaById(replicaId: number)
    if activeReplicas[replicaId] then
        return activeReplicas[replicaId]
    end

    local replica
    repeat
        replica = Nodes.CLIENT_PARTY_REPLICA_RECEIVED:GetSignal():Wait()
    until replica.Id == replicaId
    return replica
end

ReplicaClient.OnNew("PlayerGroupData", function(replica: ReplicaClient.Replica)
    if replica.Data.Type ~= "Party" then
        return
    end

    -- Track active replicas
    activeReplicas[replica.Id] = replica

    replica.Maid:Add(function()
        activeReplicas[replica.Id] = nil
    end)

    -- Track current party
    if isPlayerInParty(replica) then
        setCurrentPartyReplica(replica)
    end
    replica.Maid:Add(function()
        clearCurrentPartyReplica(replica)
    end)
    replica:OnChange(function(action: "Set" | "SetValues" | "TableInsert" | "TableRemove", path: { any })
        if path[1] ~= "Players" then
            return
        end

        local isInParty = isPlayerInParty(replica)
        if isInParty and currentPartyReplica ~= replica then
            setCurrentPartyReplica(replica)
        elseif not isInParty and currentPartyReplica == replica then
            clearCurrentPartyReplica(replica)
        end
    end)

    Nodes.CLIENT_PARTY_REPLICA_RECEIVED:FireSelf(replica)

    -- Track all public parties
    replica.Maid:Add(
        Nodes.HOOK_REPLICA_TO_STATE_KEY:InvokeSelf(replica, Dependencies.PublicParties, tostring(replica.Id))
    )
end)

Nodes.PARTY_GET_CURRENT_REPLICA:Connect(getCurrentPartyDataReplica)
Nodes.PARTY_WAIT_FOR_CURRENT_REPLICA:Connect(waitForCurrentPartyReplica)
Nodes.PARTY_WAIT_FOR_REPLICA_BY_ID:Connect(waitForPartyReplicaById)
