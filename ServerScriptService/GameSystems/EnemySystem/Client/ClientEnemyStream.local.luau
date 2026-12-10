-- Applies EnemySystem.EnemyStream packets. Health numbers go through ReplicaClient so
-- OnSet, OnChange and ClientData listeners fire as before, and damage numbers are
-- re-fired as the replica's "di" event (amount as a number) for MountDamageIndicator.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EnemyStreamCodec = require(Shared:WaitForChild("EnemyStreamCodec"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

-- Replica:Set hands the path to listeners without keeping or changing it, so one path
-- table per field is reused instead of allocating one per value.
local fieldPaths: { [string]: { string } } = {}

local function applyField(id: number, field: string, value: number)
    local path = fieldPaths[field]
    if not path then
        path = { field }
        fieldPaths[field] = path
    end
    ReplicaClient.ApplyExternalSet(id, path, value)
end

local function showIndicator(id: number, typeId: string?, amount: number)
    local replica = ReplicaClient.FromId(id)
    if replica then
        -- The exported Replica type only lists Connect on OnClientEvent.
        -- MountDamageIndicator takes the amount as a number here (Base62 strings on the
        -- remote path).
        (replica.OnClientEvent :: any):Fire("di", typeId, amount)
    end
end

Nodes.ENEMY_STREAM:Connect(function(packet: any)
    if typeof(packet) == "buffer" then
        EnemyStreamCodec.DecodeFields(packet, applyField)
    end
end)

Nodes.ENEMY_INDICATORS:Connect(function(packet: any)
    if typeof(packet) == "buffer" then
        EnemyStreamCodec.DecodeIndicators(packet, showIndicator)
    end
end)
