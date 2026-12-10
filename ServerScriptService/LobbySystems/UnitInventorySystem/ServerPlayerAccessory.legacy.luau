local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local AccessoriesStorage = ServerStorage.Assets.Accessories
local ReplicaServer = require("@game/ServerStorage/Modules/ReplicaServerBindings")

local Players = game:GetService("Players")

local Nodes = require(ReplicatedStorage.Nodes)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)

local PlayerAccessoryReplica = ReplicaServer.New({
    Token = ReplicaServer.Token("PlayerAccessoryData"),
    Data = {}
})

local function GetReplicatedAccessoryList(player: Player): { { Id: string, Name: string } }
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return {}
    end

    local accessories = {}
    for _, accessoryId in playerClass:GetEquippedPlayerAccessoryIds() do
        local accessoryData = playerClass:GetAccessoryData(accessoryId)
        if accessoryData then
            table.insert(accessories, {
                Id = accessoryId,
                Name = accessoryData.Asset
            })
        end
    end
    return accessories
end

local function UpdateReplicatedPlayerAccessoryData(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local accessories = GetReplicatedAccessoryList(player)
    if #accessories == 0 then
        PlayerAccessoryReplica:Set({ player.Name }, nil)
    else
        PlayerAccessoryReplica:Set({ player.Name }, accessories)
    end
end

local function UpdateReplication(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end
    PlayerAccessoryReplica:Subscribe(player)
end

local function ApplyPlayerAccessories(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local character = player.Character
    if not character then
        return
    end

    local accessories = {}
    for _, accessoryId in playerClass:GetEquippedPlayerAccessoryIds() do
        local accessoryData = playerClass:GetAccessoryData(accessoryId)
        -- same idea as AssetProviderServer.getAsset
        local accessoryName = accessoryData.Asset
        local accessory = AccessoriesStorage:FindFirstChild(accessoryName)

        if not accessory then
            Nodes.DOWNLOAD_ASSET_FROM_NAME:FireSelf(accessoryName, "Accessories") --could i use invokeself? i think ricky said not to usually? (can't remember)
            local tries = 0
            repeat
                task.wait(1)
                accessory = AccessoriesStorage:FindFirstChild(accessoryName)
                tries += 1
            until accessory or tries >= 30
        end
        if not accessory then
            warn(`accessory :{accessoryName} failed to load`)
            return
        end -- accessory failed to load
        if not player or not player:IsDescendantOf(Players) then
            return
        end -- user left while loading
        local accessoryData = playerClass:GetAccessoryData(accessoryId)
        if accessoryData then
            table.insert(accessories, {
                Id = accessoryId,
                Name = accessoryName
            })
        end
    end

    UnitUtils:SetupPlayerAccessories(character, accessories)
end

local function OnPlayerClassAdded(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        warn(`no player class for {player}`)
        return
    end

    UpdateReplicatedPlayerAccessoryData(player)
    UpdateReplication(player)

    playerClass.Maid:GiveTask(player.CharacterAppearanceLoaded:Connect(function()
        PlayerAccessoryReplica:FireAllClients(player)
    end))
end

local function EquipAccessoryToPlayerRequest(player: Player, accessoryId: string)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end
    if not playerClass:IsUnitManagementAllowed() then
        return
    end --idk if this is necessary tbh
    if not playerClass:Debounce("EquipPlayerAccessory", 0.25) then
        return
    end

    return playerClass:EquipPlayerAccessory(accessoryId)
end

local function UnequipAccessoryFromPlayerRequest(player: Player, accessoryId: string)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end
    if not playerClass:IsUnitManagementAllowed() then
        return
    end --idk if this is necessary tbh
    if not playerClass:Debounce("UnequipPlayerAcessory", 0.25) then
        return
    end

    return playerClass:UnequipPlayerAccessory(accessoryId)
end

local function OnPlayerRemoving(player: Player)
    PlayerAccessoryReplica:Set({ player.Name }, nil)
    PlayerAccessoryReplica:Unsubscribe(player)
end

-- requests n such

Nodes.ACCESSORY_PLAYER_UPDATED:IgnoreClient()
Nodes.ACCESSORY_PLAYER_UPDATED:Connect(function(player)
    UpdateReplicatedPlayerAccessoryData(player)
end)

Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(OnPlayerClassAdded)
Players.PlayerRemoving:Connect(OnPlayerRemoving)

-- player accessories
Nodes.ACCESSORY_EQUIP_PLAYER:Connect(EquipAccessoryToPlayerRequest)
Nodes.ACCESSORY_UNEQUIP_PLAYER:Connect(UnequipAccessoryFromPlayerRequest)
