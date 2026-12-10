local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {}

export type ShopItem = {
    Name: string,
    Amount: number?,
    Price: number,
    Stock: number?,
    Restocks: boolean?,
    InventoryLimit: number?,
    Currency: string?,
    Category: number?
}

export type Properties = {
    DataKey: Fusion.UsedAs<string>?,
    ShopKey: Fusion.UsedAs<string>?,
    ShopData: Fusion.UsedAs<{ [string]: any }>?,
    PlayerData: Fusion.UsedAs<{ [string]: any }>?,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local shop = scope:KeyOf(props.ShopData or Dependencies.ShopData, props.DataKey)
    local shopKey = scope:Fallback(props.ShopKey, "Shop")

    local shops = scope:Fallback(scope:KeyOf(shop, "Shops"), scope:KeyOf(Dependencies.Information.Shops, props.DataKey))
    local shopData = scope:KeyOf(shops, shopKey)
    local items = scope:Fallback(scope:KeyOf(shopData, "Items"), {})
    local _trades = scope:KeyOf(shopData, "Trades")
    local currency = scope:KeyOf(shopData, "Currency")
    local categories = scope:Fallback(scope:KeyOf(shopData, "Categories"), { "Shop Items" })
    local restockTime = scope:KeyOf(shopData, "RestockTime")
    local featuredAsset = scope:KeyOf(shopData, "FeaturedAsset")

    local rawGradient = scope:KeyOf(shopData, "Gradient")
    local gradient = scope:Switch(rawGradient)(Colors.Gradients, rawGradient)

    return {
        Data = shop,
        DataKey = props.DataKey,
        ShopKey = shopKey,
        Items = items,
        ItemSet = scope:StableKeys(items),
        Currency = currency,
        Categories = categories,

        Name = scope:KeyOf(shopData, "Name"),
        Gradient = gradient,
        RestockTime = restockTime,
        Restocks = scope:IsValid(restockTime, "number"),
        PurchaseHistory = scope:KeyOf(
            props.PlayerData or Dependencies.PlayerData,
            "ShopData",
            "PurchaseHistory",
            props.DataKey,
            shopKey
        ),
        PlayerResetKey = scope:KeyOf(
            props.PlayerData or Dependencies.PlayerData,
            "ShopData",
            "ResetKeys",
            props.DataKey,
            shopKey
        ),
        ShopResetKey = scope:KeyOf(shop, "ResetKeys", shopKey),
        ShopKeys = scope:StableKeys(shops),
        Shops = shops,

        Currencies = scope:Computed(function(use, scope: typeof(scope))
            local items = use(items) or {}
            local currency = use(currency)
            local currencies = {}

            if currency then
                table.insert(currencies, currency)
            end
            for _, shopItemInfo in items do
                local purchaseCurrency = shopItemInfo.Currency

                if purchaseCurrency and not table.find(currencies, purchaseCurrency) then
                    table.insert(currencies, purchaseCurrency)
                end
            end
            table.sort(currencies)
            return currencies
        end),

        FeaturedAsset = featuredAsset,
        HasFeaturedAsset = scope:IsValid(featuredAsset)
    }
end

export type State = typeof(processor())
return processor
