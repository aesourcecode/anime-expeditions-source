local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Fusion = require("@packages/Fusion")
local innerScope = Fusion.innerScope
local peek = Fusion.peek

return function(scope: Fusion.Scope, partyData: Fusion.UsedAs<any>): Fusion.Value<number?>
    local scope = innerScope(scope, Fusion)
    local endTime = scope:Value(nil)
    local replicas = {}
    local alive = true

    if not RunService:IsRunning() then
        return endTime
    end

    local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
    local localPlayer = Players.LocalPlayer

    local function update()
        if not alive then
            return
        end

        local party = peek(partyData)
        local queueData = party and peek(party.QueueData)
        local players = party and peek(party.Players)
        local selectedEndTime
        local selectedId = -1

        if localPlayer and players and table.find(players, localPlayer) and queueData then
            for replica in replicas do
                local data = replica.Data
                local riftQueue = data and data.QueueData
                if not data or not data.IsActive or not riftQueue then
                    continue
                end
                if not table.find(data.Players or {}, localPlayer) then
                    continue
                end
                if riftQueue.HostUserId ~= queueData.HostUserId then
                    continue
                end
                if riftQueue.Gamemode ~= queueData.Gamemode or riftQueue.MapName ~= queueData.MapName then
                    continue
                end

                local deadline = data.EndTime
                if type(deadline) == "number" and deadline > 0 and deadline < math.huge and replica.Id > selectedId then
                    selectedEndTime = deadline
                    selectedId = replica.Id
                end
            end
        end

        endTime:set(selectedEndTime)
    end

    table.insert(scope, scope:Observer(partyData):onChange(update))
    local newConnection = ReplicaClient.OnNew("RiftPortal", function(replica)
        if not alive or not replica.Data or replicas[replica] then
            return
        end

        local connection = replica:OnChange(function(_, path)
            local key = path[1]
            if key == nil or key == "EndTime" or key == "Players" or key == "QueueData" or key == "IsActive" then
                update()
            end
        end)
        local cleanupToken = replica.Maid:Add(function()
            replicas[replica] = nil
            update()
        end)
        replicas[replica] = { Connection = connection, CleanupToken = cleanupToken }
        update()
    end)
    table.insert(scope, function()
        alive = false
        newConnection:Disconnect()
        for _, binding in replicas do
            binding.Connection:Disconnect()
            binding.CleanupToken:Destroy()
        end
        table.clear(replicas)
    end)

    return endTime
end
