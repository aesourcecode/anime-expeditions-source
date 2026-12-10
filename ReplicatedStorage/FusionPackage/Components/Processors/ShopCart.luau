local HttpService = game:GetService("HttpService")

local Package = script:FindFirstAncestor("FusionPackage")
local Cart = require(Package.Components.Shop.ShopBuyAll.Cart)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local ShopDataProcessor = require(Package.Components.Processors.ShopData)
local ShopItemProcessor = require(Package.Components.Processors.ShopItem)
local State = require(Package.State)
local innerScope = Fusion.innerScope

export type Properties = {
    ShopStates: ShopDataProcessor.State,
    ItemProcessor: typeof(ShopItemProcessor)?
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)
    local shopStates = props.ShopStates
    local ItemProcessor = props.ItemProcessor or ShopItemProcessor

    -- Item States
    local itemStates = scope:ForPairs(scope:StableKeys(shopStates.Items), function(use, scope, index)
        return index,
            ItemProcessor(scope, {
                ShopStates = shopStates,
                Info = scope:KeyOf(shopStates.Items, index),
                Index = index
            })
    end)

    -- Stock and Prices
    local entries = scope:Computed(function(use)
        local output = {}
        local items = use(shopStates.Items) or {}
        local dataKey = use(shopStates.DataKey)
        local shopKey = use(shopStates.ShopKey)
        local resetKey = use(shopStates.ShopResetKey)
        local inventorySizes = use(Shared.InventorySizes) or {}

        for index, states in use(itemStates) do
            local info = items[index]
            local stock = use(states.Stock)
            local currency = use(states.Currency)
            if
                not info
                or type(info.Stock) ~= "number"
                or not math.isfinite(info.Stock)
                or type(stock) ~= "number"
                or not math.isfinite(stock)
                or stock < 1
                or type(currency) ~= "string"
            then
                continue
            end

            local amount = info.Amount or 1
            local assetType = use(states.Type)
            local typeInfo = Dependencies.Information.AssetTypes[assetType]
            local sharedInventory = typeInfo and not typeInfo.Stackable
            local inventoryKey = if sharedInventory then "type:" .. assetType else "asset:" .. info.Name
            local owned = if sharedInventory then inventorySizes[assetType] or 0 else use(states.OwnedAmount) or 0
            local inventoryLimit = use(states.InventoryLimit) or math.huge
            local identity = HttpService:JSONEncode({
                dataKey or "",
                shopKey or "",
                resetKey or 0,
                index,
                info.Name,
                amount,
                currency,
                info.Data or {}
            })

            local ownedAmount = if type(owned) == "number" then owned else 0
            local limit = if type(inventoryLimit) == "number" then inventoryLimit else math.huge

            table.insert(output, {
                Index = index,
                Identity = identity,
                Asset = info.Name,
                InventoryKey = inventoryKey,
                DisplayName = Dependencies.Information:GetAssetDisplayName(info.Name) or info.Name,
                Amount = amount,
                Stock = math.floor(stock),
                MaxAmount = Cart.GetMaximum(stock, limit, ownedAmount, amount),
                Price = math.max(use(states.Price) or 0, 0),
                Currency = currency,
                Balance = use(states.CurrencyAmount) or 0,
                OwnedAmount = ownedAmount,
                InventoryLimit = limit,
                ItemStates = states
            })
        end

        table.sort(output, function(a, b)
            return a.Index < b.Index
        end)
        return output
    end)

    return {
        Entries = entries,
        HasStock = scope:Computed(function(use)
            return #use(entries) > 0
        end)
    }
end

export type State = typeof(processor())
return processor
