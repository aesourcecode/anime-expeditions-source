local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)
local ItemUtils = require(ReplicatedStorage.Shared.ItemUtils)
local AssetLoader = require(ReplicatedStorage.Shared.AssetLoader)

local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local GetAssetModels = {}

local function bindGetAssetModel(callback: (
    assetType: Types.PossibleAssetType,
    assetId: Types.AssetID,
    assetData: Types.AssetData
) -> Model?)
    table.insert(GetAssetModels, callback)
end
Nodes.BIND_GET_ASSET_MODEL:IgnoreClient()
Nodes.BIND_GET_ASSET_MODEL:Connect(bindGetAssetModel)

-- TODO: I think this can just be integrated into assetloader for items, but if a SubType
-- of an item needs to be fetched differently then this could be used for now
local function getAssetModel(
    assetType: Types.PossibleAssetType,
    assetId: Types.AssetID,
    assetData: Types.AssetData
): Model?
    for _, callback in GetAssetModels do
        local assetModel = callback(assetType, assetId, assetData)
        if assetModel then
            return assetModel
        end
    end
    return AssetLoader:GetAsset(assetData.Asset, assetData, assetType)
end

local function getEquippedAsset(player: Player): Types.AssetID?
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end
    return playerClass:SessionGet({ "EquippedAssetId" })
end

local function getEquippedAssetModel(player: Player): Model?
    local currentEquippedAssetId = getEquippedAsset(player)
    if not currentEquippedAssetId then
        return
    end
    return player.Character and player.Character:FindFirstChild(currentEquippedAssetId)
end

local function unequipAssetModel(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local currentEquippedAssetId = getEquippedAsset(player)
    if not currentEquippedAssetId then
        return
    end

    playerClass:SessionSet({ "EquippedAssetId" }, nil)
    return ItemUtils:UnequipModelFromCharacter(player.Character, currentEquippedAssetId)
end

local function equipAssetModel(player: Player, assetType: Types.PossibleAssetType, assetId: Types.AssetID): Model?
    local playerClass = PlayerClasses[player]
    assert(playerClass, `PlayerClass not found for {player.Name}!`)

    local assetData: Types.AssetData = playerClass:GetAssetData(assetType, assetId)
    if not assetData or not assetData.Asset then
        return
    end

    local currentEquippedAssetId = getEquippedAsset(player)
    if currentEquippedAssetId == assetId then
        return
    end
    unequipAssetModel(player)

    local model = getAssetModel(assetType, assetId, assetData)
    if not model then
        warn(`No model found for asset {assetData.Asset} ({assetType})`)
        return
    end

    local equippedModel = ItemUtils:EquipModelToCharacter(player.Character, model, assetData)
    if equippedModel then
        equippedModel.Name = assetId
        playerClass:SessionSet({ "EquippedAssetId" }, assetId)
        return equippedModel
    end
end

Nodes.PLAYER_CLASS_LOADED:Connect(function(player, playerClass)
    local function onCharacterAdded(character)
        unequipAssetModel(player)
    end
    player.CharacterAdded:Connect(onCharacterAdded)
    if player.Character then
        task.spawn(function()
            onCharacterAdded(player.Character)
        end)
    end
end)

Nodes.ASSET_GET_EQUIPPED:IgnoreClient()
Nodes.ASSET_GET_EQUIPPED:Connect(getEquippedAsset)

Nodes.ASSET_GET_EQUIPPED_MODEL:IgnoreClient()
Nodes.ASSET_GET_EQUIPPED_MODEL:Connect(getEquippedAssetModel)

Nodes.ASSET_EQUIP_MODEL:IgnoreClient()
Nodes.ASSET_EQUIP_MODEL:Connect(equipAssetModel)

Nodes.ASSET_UNEQUIP_MODEL:IgnoreClient()
Nodes.ASSET_UNEQUIP_MODEL:Connect(unequipAssetModel)
