local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local UnitUtils = require(Shared:WaitForChild("UnitUtils"))

local isOtherCosmeticsEnabled = true
local localPlayer = Players.LocalPlayer
local replica: ReplicaClient.Replica

type ReplicatedPlayerAccessoryEntry = {
    Id: string,
    Name: string
}

local pendingUpdates = {}

local function EquipPlayerAccessories(player: Player, accessories: { ReplicatedPlayerAccessoryEntry })
    local character = player.Character or player.CharacterAdded:Wait()
    UnitUtils:SetupPlayerAccessories(character, accessories)
end

local function UnequipPlayerAccessories(player: Player)
    local character = player.Character
    if not character then
        return
    end
    UnitUtils:RemovePlayerAccessories(character)
end

local function UpdatePlayerAccessories(player: Player, accessories: { ReplicatedPlayerAccessoryEntry }?)
    -- print("UpdatePlayerAccessories", player.Name, accessories)
    if pendingUpdates[player] then
        task.cancel(pendingUpdates[player])
    end

    pendingUpdates[player] = task.delay(0, function() -- 1 frame delay btw, just to be sure
        UnequipPlayerAccessories(player)

        if accessories and #accessories > 0 and (isOtherCosmeticsEnabled or player == localPlayer) then
            EquipPlayerAccessories(player, accessories)
        end

        pendingUpdates[player] = nil
    end)
end

local function UpdateAllPlayerAccessories()
    -- print("UpdateAllPlayerAccessories", replica.Data)
    for playerName, accessories in replica and replica.Data or {} do
        local player = Players:FindFirstChild(playerName)
        if not player then
            continue
        end
        task.spawn(UpdatePlayerAccessories, player, accessories)
    end
end

local function UnequipAllPlayerAccessories()
    for _, player in Players:GetPlayers() do
        if player == localPlayer then
            continue
        end
        UnequipPlayerAccessories(player)
    end
end

ReplicaClient.OnNew("PlayerAccessoryData", function(newReplica: ReplicaClient.Replica)
    replica = newReplica
    UpdateAllPlayerAccessories()

    replica.OnClientEvent:Connect(function(player: Player)
        UpdatePlayerAccessories(player, replica.Data[player.Name])
    end)

    replica:OnChange(function(_, path: { any })
        local playerName = path[1]
        local accessories = replica.Data[playerName]
        local player = Players:FindFirstChild(playerName)
        if not player then
            return
        end

        if accessories then
            UpdatePlayerAccessories(player, accessories)
        else
            UnequipPlayerAccessories(player)
        end
    end)

    replica.Maid:Add(UnequipAllPlayerAccessories)
end)

Nodes.BIND_SETTING:InvokeSelf("OtherCosmeticEnabled", function(isEnabled: boolean)
    isOtherCosmeticsEnabled = isEnabled
    UpdateAllPlayerAccessories()
end)
