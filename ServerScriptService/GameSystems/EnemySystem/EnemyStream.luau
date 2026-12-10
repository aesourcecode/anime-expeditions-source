-- Sends enemy and summon health numbers as one packed buffer per match, and damage
-- numbers as one per player, every 0.1 s, instead of one Replica remote per field or hit
-- per player. Values still live in replica.Data, so server reads and new subscribers are
-- unchanged. Off unless this module's "Enabled" attribute is true; while off, Set and
-- SendIndicator send exactly as they did before.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local EnemyStreamCodec = require(ReplicatedStorage.Shared.EnemyStreamCodec)
local Nodes = require(ReplicatedStorage.Nodes)
local ReplicaServer = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local ReplicaUtils = require(ReplicatedStorage.Shared.ReplicaUtils)
local Utils = require(ReplicatedStorage.Shared.Utils)

local FLUSH_INTERVAL = 0.1
local DEFERRED_TIME = 0.1
local REPLICATION_ALL = "ALL"

type IndicatorList = {
    Count: number,
    Players: { Player },
    Ids: { number },
    Types: { string? },
    Amounts: { number }
}

local fieldsNode = Nodes.ENEMY_STREAM
local indicatorsNode = Nodes.ENEMY_INDICATORS
fieldsNode:IgnoreClient()
indicatorsNode:IgnoreClient()

local enabled = script:GetAttribute("Enabled") == true
script:GetAttributeChangedSignal("Enabled"):Connect(function()
    enabled = script:GetAttribute("Enabled") == true
end)

local dirtyFields: { [any]: number } = {}
local queuedIndicators: { [any]: IndicatorList } = {} -- per replica
local playerIndicators: { [Player]: IndicatorList } = {} -- reused every flush
local spareLists: { IndicatorList } = {}
local lastFlush = 0

local EnemyStream = {}

local function takeList(): IndicatorList
    return table.remove(spareLists) or { Count = 0, Players = {}, Ids = {}, Types = {}, Amounts = {} }
end

local function addIndicator(list: IndicatorList, player: Player, id: number, typeId: string?, amount: number)
    local count = list.Count + 1
    list.Count = count
    list.Players[count] = player
    list.Ids[count] = id
    list.Types[count] = typeId
    list.Amounts[count] = amount
end

local function sendToSubscribers(replication: { [any]: any }, packet: buffer)
    if replication[REPLICATION_ALL] == true then
        for player in ReplicaServer.ReadyPlayers do
            fieldsNode:FireClient(player, packet)
        end
    else
        for player in replication do
            fieldsNode:FireClient(player, packet)
        end
    end
end

local function flushFields()
    -- Enemy and summon replicas share their match's replication table, so each group is
    -- one match.
    local groups: { [any]: { Replicas: { any }, Masks: { number } } } = {}
    for replica, mask in dirtyFields do
        if not ReplicaUtils:IsValidReplica(replica) then
            continue
        end
        local replication = replica.replication
        if replication == nil or next(replication) == nil then
            continue
        end
        local group = groups[replication]
        if not group then
            group = { Replicas = {}, Masks = {} }
            groups[replication] = group
        end
        table.insert(group.Replicas, replica)
        table.insert(group.Masks, mask)
    end
    table.clear(dirtyFields)

    for replication, group in groups do
        local packet = EnemyStreamCodec.EncodeFields(group.Replicas, group.Masks)
        if packet then
            sendToSubscribers(replication, packet)
        end
    end
end

local function flushIndicators()
    for replica, queued in queuedIndicators do
        if ReplicaUtils:IsValidReplica(replica) then
            for index = 1, queued.Count do
                local player = queued.Players[index]
                if not ReplicaUtils:IsReplicatingTo(replica, player) then
                    continue
                end
                local list = playerIndicators[player]
                if not list then
                    list = takeList()
                    playerIndicators[player] = list
                end
                addIndicator(list, player, queued.Ids[index], queued.Types[index], queued.Amounts[index])
            end
        end
        queued.Count = 0
        table.insert(spareLists, queued)
    end
    table.clear(queuedIndicators)

    for player, list in playerIndicators do
        if list.Count == 0 then
            continue
        end
        if player.Parent == Players then
            local packet = EnemyStreamCodec.EncodeIndicators(list.Ids, list.Types, list.Amounts, list.Count)
            if packet then
                indicatorsNode:FireClient(player, packet)
            end
        end
        list.Count = 0
    end
end

function EnemyStream:IsEnabled(): boolean
    return enabled
end

-- Writes replica.Data[field] now and replicates it with the next packet.
function EnemyStream:Set(replica: any, field: string, value: number)
    local bit = EnemyStreamCodec.BitByField[field]
    if not enabled or not bit then
        ReplicaUtils:SetDeferred(replica, { field }, value, DEFERRED_TIME)
        return
    end
    if not ReplicaUtils:IsValidReplica(replica) then
        return
    end

    local data = replica.Data
    local mask = dirtyFields[replica] or 0
    if data[field] == value and not bit32.btest(mask, bit) then
        return
    end
    data[field] = value
    dirtyFields[replica] = bit32.bor(mask, bit)
end

-- Shows a damage number above the replica's enemy to one player.
function EnemyStream:SendIndicator(replica: any, player: Player, typeId: string?, amount: number)
    if not enabled then
        replica:FireClient(player, "di", typeId, Utils:encodeBase62(amount))
        return
    end
    if not ReplicaUtils:IsValidReplica(replica) then
        return
    end

    local queued = queuedIndicators[replica]
    if not queued then
        queued = takeList()
        queuedIndicators[replica] = queued
    end
    addIndicator(queued, player, replica.Id, typeId, amount)
end

-- Call right before destroying a replica: its queued damage numbers go out now (so the
-- killing hit still shows) and its queued fields are dropped.
function EnemyStream:FlushReplica(replica: any)
    if replica == nil then
        return
    end
    dirtyFields[replica] = nil
    local queued = queuedIndicators[replica]
    if not queued then
        return
    end
    queuedIndicators[replica] = nil

    if ReplicaUtils:IsValidReplica(replica) then
        for index = 1, queued.Count do
            local player = queued.Players[index]
            if player.Parent == Players then
                replica:FireClient(player, "di", queued.Types[index], Utils:encodeBase62(queued.Amounts[index]))
            end
        end
    end
    queued.Count = 0
    table.insert(spareLists, queued)
end

RunService.Heartbeat:Connect(function()
    if next(dirtyFields) == nil and next(queuedIndicators) == nil then
        return
    end
    local now = os.clock()
    if now - lastFlush < FLUSH_INTERVAL then
        return
    end
    lastFlush = now
    flushFields()
    flushIndicators()
end)

Players.PlayerRemoving:Connect(function(player: Player)
    local list = playerIndicators[player]
    if list then
        playerIndicators[player] = nil
        list.Count = 0
        table.insert(spareLists, list)
    end
end)

return EnemyStream
