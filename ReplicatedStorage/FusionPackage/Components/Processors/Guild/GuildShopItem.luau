local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local GuildProcessor = require(Package.Components.Processors.Guild)

type Properties = {
    GuildStates: GuildProcessor.State,
    ProductId: Fusion.UsedAs<string>?,
    Info: Fusion.UsedAs<{
        ProductId: string,
        DisplayName: string,
        Description: string,
        Price: number?
    }>,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)
    local guildStates = props.GuildStates

    local guildInfo = Dependencies.Information.GuildInfo
    local productInfo = scope:Fallback(
        props.Info,
        scope:Computed(function(use, scope: typeof(scope))
            local productId = use(props.ProductId)
            return guildInfo:GetProductInfo(productId)
        end)
    )
    local productId = scope:Fallback(props.ProductId, scope:KeyOf(productInfo, "ProductId"))
    local price = scope:Output(guildInfo.GetProductPrice, guildInfo, productId, guildStates.Data)

    local stock = scope:KeyOf(productInfo, "Stock")
    local purchaseCount = scope:KeyOf(guildStates.Data, "PurchasedProducts", productId)
    local stockLeft = scope:Computed(function(use)
        local stock = use(stock) or math.huge
        local purchaseCount = use(purchaseCount) or 0
        return math.max(stock - purchaseCount, 0)
    end)

    return {
        Info = productInfo,
        ProductId = productId,
        DisplayName = scope:KeyOf(productInfo, "DisplayName"),
        Description = scope:KeyOf(productInfo, "Description"),
        Icon = scope:KeyOf(productInfo, "Icon"),
        Currency = scope:Fallback(scope:KeyOf(productInfo, "Currency"), "Gold"),
        Price = price,

        Stock = stockLeft,
        MaxStock = stock
    }
end

export type State = typeof(processor())
return processor
