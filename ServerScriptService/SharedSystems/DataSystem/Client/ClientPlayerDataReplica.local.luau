local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Remote = require("@packages/ReplicaShared").getRemote()
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

-- Fallback transport for the ready signal (see ServerReplicaHandler): the Nodes request
-- path was observed being silently dropped client->server, deadlocking the join. This
-- plain RemoteEvent rides the same transport as Replica itself.
local ReadyFallbackRemote = Remote.New("ReplicaSubscribeReadyFallback")
local _playerDataReplica
local pathListeners = {}

local function setupReplica(replica: ReplicaClient.Replica)
    if not replica then
        return
    end
    _playerDataReplica = replica

    Nodes.CLIENT_PLAYER_REPLICA_LOADED:FireSelf(replica)
    Nodes.CLIENT_PLAYER_REPLICA_RECEIVED:FireServer()

    replica:OnChange(function(action: "Set" | "SetValues" | "TableInsert" | "TableRemove", path: { string })
        if action == "SetValues" then
            path = table.clone(path)
            table.remove(path)
        end

        local concatPath = table.concat(path, ",")
        local listeners = pathListeners[concatPath]
        if listeners then
            local newValue = Nodes.GET_DATA_VALUE:InvokeSelf(path)

            for callback in listeners do
                task.spawn(callback, newValue)
            end
        end
    end)
end

local function getPlayerReplica(): ReplicaClient.Replica
    if not _playerDataReplica then
        repeat
            task.wait()
        until _playerDataReplica
    end
    return _playerDataReplica
end

local function getDataValue(path: string | { string })
    local _unusedPlayerDataReplica = getPlayerReplica()
    local value = _playerDataReplica.Data

    if type(path) == "string" then
        path = { path }
    end
    for _, key in path :: { string } do
        value = value[key]

        if type(value) ~= "table" then
            return value
        end
    end
    return value
end

local function bindToPath(path: { string }, callback: (newValue: any) -> ())
    local concatPath = table.concat(path, ",")
    local listeners = pathListeners[concatPath]
    if not listeners then
        listeners = {}
        pathListeners[concatPath] = listeners
    end

    listeners[callback] = true
    task.spawn(callback, getDataValue(path))

    return function()
        listeners[callback] = nil

        if not next(listeners) then
            pathListeners[concatPath] = nil
        end
    end
end

Nodes.GET_PLAYER_REPLICA:Connect(getPlayerReplica)
Nodes.GET_DATA_VALUE:Connect(getDataValue)
Nodes.BIND_TO_PLAYER_DATA_PATH:Connect(bindToPath)

ReplicaClient.OnNew("PlayerData", setupReplica)

-- Signal subscribe-readiness robustly. If this single request is ever lost or raced, the
-- server never subscribes this client to any replica: player data stays loaded
-- server-side but is never replicated, and the join screen never closes. Connect before
-- requesting, cover the already-ready case, and keep re-sending until the player data
-- replica actually arrives (the server dedupes repeats via its readyPlayers flag).
local function signalSubscribeReady()
    ReadyFallbackRemote:FireServer()
    Nodes.REPLICA_SUBSCRIBE_READY:Request()
end

ReplicaClient.OnLocalReady:Connect(function()
    signalSubscribeReady()
end)
ReplicaClient.RequestData()
if ReplicaClient.IsReady then
    signalSubscribeReady()
end

task.spawn(function()
    while not _playerDataReplica do
        task.wait(2)
        if ReplicaClient.IsReady and not _playerDataReplica then
            signalSubscribeReady()
        end
    end
end)
