local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local ShopItemProcessor = require(Package.Components.Processors.ShopItem)
local Components = {
    ShopItemProcessor = require(Package.Components.Processors.ShopItem)
}

type Properties = ShopItemProcessor.Properties & {
    Index: Fusion.UsedAs<number>?
}

-- Match currencies live in GamePlayerState, not the inventory. A game shop can declare
-- its own in its shop data as CurrencyPaths = { [currency] = { ...GamePlayerState keys }
-- }; anything else uses the inventory amount.
local CURRENCY_PATHS = {
    Yen = { "Yen" }
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local shopStates = props.ShopStates
    local shopItemStates = scope:ShopItemProcessor(props)

    -- Price
    local shopCurrencyPaths = scope:KeyOf(shopStates.Shops, shopStates.ShopKey, "CurrencyPaths")
    local currencyAmount = scope:Computed(function(use, scope: typeof(scope))
        local currency = use(shopItemStates.Currency)
        local path = currency and ((use(shopCurrencyPaths) or {})[currency] or CURRENCY_PATHS[currency])
        if not path then
            return use(shopItemStates.CurrencyAmount)
        end

        local output = use(Dependencies.GamePlayerState)
        for _, key in path do
            if type(output) ~= "table" then
                return nil
            end
            output = use(output[key])
        end
        return output
    end)
    local hasSufficientCurrency = scope:Computed(function(use, scope: typeof(scope))
        local currencyAmount = use(currencyAmount) or 0
        local price = use(shopItemStates.OriginalPrice) or 0
        local discount = use(shopItemStates.Discount) or 0
        return currencyAmount >= price - discount
    end)

    -- Stock
    local stock = scope:KeyOf(shopItemStates.ShopItemInfo, "Stock")
    local shopPurchaseHistory = scope:KeyOf(shopStates.Data, "PurchaseHistory", Players.LocalPlayer, shopStates.ShopKey)
    local itemPurchaseKey = scope:ToString(props.Index)
    local purchaseCount = scope:KeyOf(shopPurchaseHistory, itemPurchaseKey)

    local stockLeft = scope:Computed(function(use, scope: typeof(scope))
        local purchaseCount = use(purchaseCount) or 0
        local stock = use(stock) or math.huge
        return stock - purchaseCount
    end)
    local isOutOfStock = scope:IsLessThan(stockLeft, 1)

    local purchasableAmount = scope:Computed(function(use, scope: typeof(scope))
        local output = use(stockLeft) or 999999

        -- Price
        local price = use(shopItemStates.Price) or 0
        local discount = use(shopItemStates.Discount) or 0
        local discountedPrice = price - discount

        if discountedPrice > 0 then
            local currencyAmount = use(currencyAmount) or 0
            output = math.min(output, math.floor(currencyAmount / discountedPrice))
        end

        -- Inventory Limit
        local inventoryLimit = use(shopItemStates.InventoryLimit)
        if math.isfinite(inventoryLimit) then
            local assetCount = use(shopItemStates.OwnedAmount)
            local limitLeft = math.max(inventoryLimit - assetCount, 0)
            output = math.min(output, limitLeft)
        end
        return output
    end)
    local isPurchasable = scope:IsGreaterThan(purchasableAmount, 0)

    return Utils.merge(shopItemStates, {
        Stock = stockLeft,
        OutOfStock = isOutOfStock,

        CurrencyAmount = currencyAmount,
        HasSufficientCurrency = hasSufficientCurrency,

        Purchasable = isPurchasable,
        PurchasableAmount = purchasableAmount
    })
end

export type State = typeof(processor())
return processor
