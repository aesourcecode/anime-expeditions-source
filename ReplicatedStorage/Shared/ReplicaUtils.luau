local ReplicaUtils = {}

local batchedThreads = {}
local deferredThreads = {}

function ReplicaUtils:Get(replica, path: { string })
    local value = replica.Data

    for index, key in path do
        if index < #path then
            if type(value[key]) == "table" then
                value = value[key]
            else
                return
            end
        else
            return value[key]
        end
    end
end

function ReplicaUtils:RawSet(replica, path: { string }, value: any)
    local directory = replica.Data

    for index, key in path do
        if index < #path then
            directory = directory[key]
        else
            directory[key] = value
        end
    end
end

function ReplicaUtils:CancelDeferred(replica, path: { string })
    local stringPath = table.concat(path, ".")
    local replicaThreads = deferredThreads[replica]
    if not replicaThreads then
        return
    end

    local thread = replicaThreads[stringPath]
    if thread then
        task.cancel(thread)
        replicaThreads[stringPath] = nil
    end
end

function ReplicaUtils:IsValidReplica(replica): boolean?
    if not replica or not next(replica) then
        return false
    end
    if replica.Destroyed then
        return false
    end
    return true
end

function ReplicaUtils:SetDeferred(replica, path: { string }, value: any, deferTime: number?): thread
    if not ReplicaUtils:IsValidReplica(replica) then
        return
    end

    local deferTime = deferTime or 0
    ReplicaUtils:RawSet(replica, path, value)

    local stringPath = table.concat(path, ".")
    local replicaThreads = deferredThreads[replica]

    if not replicaThreads then
        replicaThreads = {}
        deferredThreads[replica] = replicaThreads

        replica.Maid:Add(function()
            for _, thread in replicaThreads do
                task.cancel(thread)
            end
            table.clear(replicaThreads)
            deferredThreads[replica] = nil
        end)
    end

    if not replicaThreads[stringPath] then
        replicaThreads[stringPath] = task.delay(deferTime, function()
            replicaThreads[stringPath] = nil

            if ReplicaUtils:IsValidReplica(replica) then
                replica:Set(path, ReplicaUtils:Get(replica, path))
            end
        end)
    end

    return replicaThreads[stringPath]
end

function ReplicaUtils:SetBatched(replica, path: { string }, value: any, deferTime: number?)
    if not ReplicaUtils:IsValidReplica(replica) then
        return
    end

    local deferTime = deferTime or 0
    ReplicaUtils:RawSet(replica, path, value)

    local stringPath = table.concat(path, ".")
    local batchData = batchedThreads[replica]

    if not batchData then
        local paths = {}
        local maidToken = replica.Maid:Add(function()
            task.cancel(batchData.BatchThread)
            batchedThreads[replica] = nil
            table.clear(batchData)
        end)

        batchData = {
            Paths = paths,
            BatchThread = task.delay(deferTime, function()
                local ops = {}

                for stringPath, path in paths do
                    table.insert(ops, {
                        path = path,
                        value = ReplicaUtils:Get(replica, path)
                    })
                end
                replica:Write("ApplyOps", ops)
                maidToken:Destroy()
                batchedThreads[replica] = nil
                table.clear(batchData)
            end)
        }
        batchedThreads[replica] = batchData
    end
    if not batchData.Paths[stringPath] then
        batchData.Paths[stringPath] = path
    end
end

function ReplicaUtils:ReconcilePath(replica, path: { any })
    if replica.Destroyed then
        return
    end

    local currentValue, currentPath = replica.Data, {}

    for _, key in path do
        table.insert(currentPath, key)

        if currentValue[key] == nil then
            replica:Set(currentPath, {})
        end

        currentValue = currentValue[key]
    end
    return currentValue
end

function ReplicaUtils:ReconcileSet(replica, path: { any }, value: any)
    if replica.Destroyed then
        return
    end

    local reconcilePath = table.clone(path)
    table.remove(reconcilePath)

    ReplicaUtils:ReconcilePath(replica, reconcilePath)
    replica:Set(path, value)
end

function ReplicaUtils:BindReplicaValue(replica, path: { any }, callback: (newValue: any) -> ())
    callback(ReplicaUtils:Get(replica, path))

    return replica:OnChange(function(_, changedPath: { any })
        for index = 1, math.min(#changedPath, #path) do
            if changedPath[index] ~= path[index] then
                return
            end
        end
        callback(ReplicaUtils:Get(replica, path))
    end)
end

-- Returns whether the specified replica is currently replicating to the passed player
function ReplicaUtils:IsReplicatingTo(replica, player: Player): boolean
    local replication = replica.replication
    return replication ~= nil and (replication["ALL"] == true or replication[player] ~= nil)
end

return ReplicaUtils
