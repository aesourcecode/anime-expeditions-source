local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")

local Information = require(Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

const ASSET_EQUIP_NODES = {
    Skin = "SKIN_EQUIP",
    Accessory = "ACCESSORY_EQUIP",
    Equipment = "EQUIPMENT_EQUIP",
    Mount = "MOUNT_EQUIP",
    Emote = "EMOTE_EQUIP",
    Payload = "PAYLOAD_EQUIP",
    FishingRod = "FISHING_ROD_EQUIP",
    Item = "ITEM_USE"
}
const ASSET_UNEQUIP_NODES = {
    Skin = "SKIN_UNEQUIP_FROM_SKIN_ID",
    Accessory = "ACCESSORY_UNEQUIP_FROM_ACCESSORY_ID",
    Equipment = "EQUIPMENT_UNEQUIP",
    Mount = "MOUNT_UNEQUIP",
    Emote = "EMOTE_UNEQUIP",
    Payload = "PAYLOAD_UNEQUIP",
    FishingRod = "FISHING_ROD_UNEQUIP",
    Item = "ITEM_USE"
}

-- // Items

local function getItemAmount(player: Player, itemName: string)
    local playerClass = PlayerClasses[player]
    return playerClass:GetAssetAmount(itemName)
end

local function addItem(player: Player, itemName: string, amount: number?)
    local playerClass = PlayerClasses[player]
    return playerClass:AddItem(itemName, amount)
end

local function removeItem(player: Player, itemName: string, amount: number?)
    local playerClass = PlayerClasses[player]
    return playerClass:RemoveItem(itemName, amount)
end

local function tryRemoveItem(player: Player, itemName: string, amount: number?)
    local playerClass = PlayerClasses[player]
    return playerClass:TryRemoveItem(itemName, amount)
end

local function useItem(player: Player, itemName: string, ...)
    local playerClass = PlayerClasses[player]
    return playerClass:Request_UseItem(itemName, ...)
end

local function quickOpenLootbox(player: Player, itemName: string, playerLimitConfirmed: boolean)
    local playerClass = PlayerClasses[player]
    if playerClass:Debounce("QuickOpenLootbox", Information.Traits.RerollDebounce) then
        local _, rewardEntries = playerClass:OpenLootbox(itemName, 1, true, playerLimitConfirmed)
        return rewardEntries
    end
end

-- // Assets

local function favoriteAsset(player: Player, assetType: string, assetId: string)
    local playerClass = PlayerClasses[player]
    return playerClass:FavoriteAsset(assetType, assetId)
end

local function lockAsset(player: Player, assetType: string, assetId: string)
    local playerClass = PlayerClasses[player]
    return playerClass:LockAsset(assetType, assetId)
end

local function sellAsset(player: Player, assetType: string, assetId: string)
    local playerClass = PlayerClasses[player]
    return playerClass:SellAsset(assetType, assetId)
end

local function sellAssets(player: Player, assetType: string, assetIds: { [string]: true })
    local playerClass = PlayerClasses[player]
    return playerClass:SellAssets(assetType, assetIds)
end

local function equipAsset(
    player: Player,
    assetType: string,
    assetId: string,
    equippingUnitId: string,
    slotIndex: number
)
    local nodeKey = ASSET_EQUIP_NODES[assetType]
    if not nodeKey then
        warn(`Unconfigured ASSET_EQUIP assetType {assetType}`)
        return
    end
    Nodes[nodeKey]:FireSelf(player, assetId, equippingUnitId, slotIndex)
end

local function unequipAsset(player: Player, assetType: string, assetId: string, extraArg: any)
    local nodeKey = ASSET_UNEQUIP_NODES[assetType]
    if not nodeKey then
        warn(`Unconfigured ASSET_UNEQUIP assetType {assetType}`)
        return
    end
    Nodes[nodeKey]:FireSelf(player, assetId, extraArg)
end

local function expandInventoryLimit(player: Player, assetType: string, amount: number)
    local inventoryLimitInfo = Information:GetInventoryLimitInfo(assetType) or {}
    if not inventoryLimitInfo.SlotCost then
        return
    end

    local playerClass = PlayerClasses[player]
    playerClass:ExpandInventoryLimit(assetType, amount)
end

-- // NODE Connections

-- Server ONLY DO NOT USE NODES TO ADD ITEMS

-- SERVER/CLIENT
Nodes.ITEM_GET_AMOUNT:Connect(getItemAmount)
Nodes.ITEM_USE:Connect(useItem)
Nodes.QUICK_OPEN_LOOTBOX:HandleRequest(quickOpenLootbox)

Nodes.ASSET_EQUIP:Connect(equipAsset)
Nodes.ASSET_UNEQUIP:Connect(unequipAsset)

Nodes.ASSET_FAVORITE:Connect(favoriteAsset)
Nodes.ASSET_LOCK:Connect(lockAsset)
Nodes.ASSET_SELL:Connect(sellAsset)
Nodes.ASSET_SELL_TABLE:Connect(sellAssets)
Nodes.EXPAND_INVENTORY_LIMIT:Connect(expandInventoryLimit)
