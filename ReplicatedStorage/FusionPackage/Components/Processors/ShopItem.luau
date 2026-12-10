local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local ShopDataProcessor = require(Package.Components.Processors.ShopData)
local Components = {
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    AssetCountProcessor = require(Package.Components.Processors.Asset.AssetCount),
    InventoryLimitProcessor = require(Package.Components.Processors.InventoryLimit)
}

export type Properties = {
    ShopStates: ShopDataProcessor.State,
    Info: Fusion.UsedAs<ShopDataProcessor.ShopItem>?,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local shopStates = props.ShopStates

    local name = scope:KeyOf(props.Info, "Name")
    local data = scope:KeyOf(props.Info, "Data")
    local amount = scope:KeyOf(props.Info, "Amount")
    local assetStates = scope:AssetDataProcessor({ Asset = name, Data = data })

    -- Price
    local price = scope:KeyOf(props.Info, "Price")
    local discount = scope:KeyOf(props.Info, "Discount")
    local isDiscounted = scope:IsValid(discount, "number")

    local currency = scope:Fallback(scope:KeyOf(props.Info, "Currency"), shopStates.Currency)
    local currencyAmount = scope:AssetCountProcessor({ Asset = currency })
    local hasSufficientCurrency = scope:Computed(function(use, scope: typeof(scope))
        local currencyAmount = use(currencyAmount) or 0
        local price = use(price) or 0
        local discount = use(discount) or 0
        return currencyAmount >= price - discount
    end)
    local discountedPrice = scope:Computed(function(use, scope: typeof(scope))
        local price = use(price) or 0
        local discount = use(discount) or 0
        return price - discount
    end)
    local discountPercentage = scope:Computed(function(use, scope: typeof(scope))
        local discount = use(discount)
        if discount then
            local price = use(price) or 1
            return discount / price
        end
    end)

    -- Stock
    local stock = scope:KeyOf(props.Info, "Stock")
    local restocks = scope:KeyOf(props.Info, "Restocks")
    local purchaseHistory = scope:KeyOf(shopStates.PurchaseHistory, name)
    local isResetKeyValid = scope:IsEqual(shopStates.ShopResetKey, shopStates.PlayerResetKey)

    local purchaseCount = scope:Computed(function(use, scope: typeof(scope))
        if use(restocks) and not use(isResetKeyValid) then
            return 0
        end
        return use(purchaseHistory)
    end)
    local stockLeft = scope:Computed(function(use, scope: typeof(scope))
        local purchaseCount = use(purchaseCount) or 0
        local stock = use(stock) or math.huge
        return stock - purchaseCount
    end)
    local isOutOfStock = scope:IsLessThan(stockLeft, 1)

    -- Inventory Limit
    local inventoryLimitStates = scope:InventoryLimitProcessor(assetStates.Type)
    local inventoryLimit = scope:Computed(function(use, scope: typeof(scope))
        local assetInventoryLimit = use(assetStates.InventoryLimit) or math.huge
        local typeInventoryLimit = use(inventoryLimitStates.Limit) or math.huge
        return math.min(assetInventoryLimit, typeInventoryLimit)
    end)
    local hasInsufficientSpace = scope:Computed(function(use, scope: typeof(scope))
        local inventoryLimit = use(inventoryLimit)
        local assetCount = use(assetStates.OwnedAmount)
        return inventoryLimit - assetCount <= 0
    end)

    local purchasableAmount = scope:Computed(function(use, scope: typeof(scope))
        local output = use(stockLeft) or 999999

        -- Price
        local price = use(price) or 0
        local discount = use(discount) or 0
        local discountedPrice = price - discount

        if discountedPrice > 0 then
            local currencyAmount = use(currencyAmount) or 0
            output = math.min(output, math.floor(currencyAmount / discountedPrice))
        end

        -- Inventory Limit
        local inventoryLimit = use(inventoryLimit)
        if math.isfinite(inventoryLimit) then
            local assetCount = use(assetStates.OwnedAmount)
            local amount = use(amount) or 1
            local limitLeft = math.max(inventoryLimit - assetCount, 0)
            local amountLimitLeft = math.floor(limitLeft / amount)
            output = math.min(output, amountLimitLeft)
        end
        return output
    end)
    local isPurchasable = scope:IsGreaterThan(purchasableAmount, 0)

    return Utils.merge(assetStates, {
        ShopItemInfo = props.Info,
        Amount = amount,

        Stock = stockLeft,
        Restocks = restocks,
        OutOfStock = isOutOfStock,

        OriginalPrice = price,
        Price = discountedPrice,
        Discount = discount,
        DiscountPercentage = discountPercentage,
        Discounted = isDiscounted,

        Currency = currency,
        CurrencyAmount = currencyAmount,
        HasSufficientCurrency = hasSufficientCurrency,

        Purchasable = isPurchasable,
        PurchasableAmount = purchasableAmount,
        InventoryLimit = inventoryLimit,
        HasInsufficientSpace = hasInsufficientSpace
    })
end

export type State = typeof(processor())
return processor
