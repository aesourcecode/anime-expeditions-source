local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local ProductProcessor = require(Package.Components.Processors.Asset.Product)

export type Offer = {
    Key: string,
    ProductStates: ProductProcessor.State,
    StartsAt: Fusion.UsedAs<number?>?,
    EndsAt: Fusion.UsedAs<number?>?,
    Badge: Fusion.UsedAs<string?>?,
    BadgeGradient: Fusion.UsedAs<ColorSequence>?,
    CanGift: Fusion.UsedAs<boolean>?
}

export type Section = {
    Key: string,
    Title: string,
    Offers: Fusion.UsedAs<{ Offer }>
}

export type Actions = {
    OnPurchase: ((product: string, productId: number) -> ())?,
    OnGift: ((product: string, giftProductId: number) -> ())?,
    OnPreview: ((product: string, productId: number) -> ())?,
    Busy: Fusion.UsedAs<boolean>?,
    Now: Fusion.UsedAs<number>?
}

return {}
