local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(script.Parent.Types)
local innerScope = Fusion.innerScope

local Components = {
    ProductProcessor = require(Package.Components.Processors.Asset.Product),
    ProductTimerProcessor = require(Package.Components.Processors.Asset.ProductTimer)
}

export type Properties = {
    Asset: string,
    StartsAt: Fusion.UsedAs<number?>?,
    EndsAt: Fusion.UsedAs<number?>?,
    Badge: Fusion.UsedAs<string?>?,
    CanGift: Fusion.UsedAs<boolean>?
}

return function(scope: Fusion.Scope, props: Properties): Types.Offer
    local scope = innerScope(scope, Fusion, State, Components)
    local product = scope:ProductProcessor({ Asset = props.Asset })
    local timer = scope:ProductTimerProcessor({ AssetStates = product })
    return {
        Key = props.Asset,
        ProductStates = product,
        StartsAt = props.StartsAt or timer.TimerStart,
        EndsAt = props.EndsAt or timer.TimerEnd,
        Badge = props.Badge,
        CanGift = props.CanGift
    }
end
