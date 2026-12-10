local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    ItemInventory = require(FusionPackage.Components.Menu.ItemInventory)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
local parameters = scope:Value()
Nodes.REGISTER_MENU:InvokeSelf("ItemInventory", isEnabled)

local screenGui = scope:ScreenGui({
    Name = "ItemInventory",
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if not use(isEnabled) then
            return
        end

        table.insert(scope, function()
            parameters:set(nil)
        end)

        return scope:ItemInventory({
            Selection = scope:KeyOf(parameters, "Selection"),
            Category = scope:KeyOf(parameters, "Category")
        })
    end)
})

scope:BindAction("FavoriteAsset", function(assetType: string, assetId: string)
    Nodes.ASSET_FAVORITE:FireServer(assetType, assetId)
end)
scope:BindAction("LockAsset", function(assetType: string, assetId: string)
    Nodes.ASSET_LOCK:FireServer(assetType, assetId)
end)
scope:BindAction("SellAsset", function(assetType: string, assetId: string)
    Nodes.ASSET_SELL:FireServer(assetType, assetId)
end)
scope:BindAction("SellAssets", function(assetType: string, assetIds: { [string]: true })
    Nodes.ASSET_SELL_TABLE:FireServer(assetType, assetIds)
end)

scope:BindAction("EquipAsset", function(...)
    Nodes.ASSET_EQUIP:FireServer(...)
end)
scope:BindAction("UnequipAsset", function(...)
    Nodes.ASSET_UNEQUIP:FireServer(...)
end)

scope:BindAction("ExpandInventory", function(inventoryType: string, ...)
    Nodes.EXPAND_INVENTORY_LIMIT:FireServer(inventoryType, ...)
end)

scope:BindAction("ItemInventory_ViewParameters", function(viewParameters: {})
    parameters:set(viewParameters)
    Nodes.TOGGLE_MENU:FireSelf("ItemInventory", true)
end)

-- Feed Unit Navigation
scope:BindAction("Navigation_FeedUnit", function()
    -- Find the player's best food item
    local playerData = peek(Dependencies.PlayerData)
    local bestExpItem, bestExp = nil, 0

    for itemName, itemData in playerData.ItemData do
        local itemInfo = Dependencies.Information:GetAsset(itemName)
        local expValue = itemInfo and itemInfo.EXP or 0

        if expValue > bestExp then
            bestExpItem, bestExp = itemName, expValue
        end
    end

    -- Auto select when opening menu
    if bestExpItem then
        parameters:set({
            Selection = bestExpItem,
            Category = "Item"
        })
    end
    Nodes.TOGGLE_MENU:FireSelf("ItemInventory", true)
end)

-- Use Item Callbacks
local registeredUseCallbacks = {}

scope:BindAction("UseItem", function(itemName: string, ...)
    if registeredUseCallbacks[itemName] then
        registeredUseCallbacks[itemName](...)
    else
        Nodes.ITEM_USE:FireServer(itemName, ...)
    end
end)

Nodes.ADD_ITEM_USE_CALLBACK:Connect(function(itemName: string, callback: () -> ())
    registeredUseCallbacks[itemName] = callback

    return function()
        if registeredUseCallbacks[itemName] == callback then
            registeredUseCallbacks[itemName] = nil
        end
    end
end)
