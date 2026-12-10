local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)

local innerScope = Fusion.innerScope
local peek = Fusion.peek

local ShopItemProcessor = require(Package.Components.Processors.ShopItem)
local Components = {
    NativeShopItem = require(Package.Components.Shop.ShopItem)
}

type Properties = {
    ItemStates: ShopItemProcessor.State,
    Inactive: Fusion.UsedAs<boolean>?,
    OnPurchase: (amount: number?) -> (),
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local item = table.clone(props.ItemStates)
    item.Purchasable = scope:And(item.Purchasable, scope:Not(props.Inactive))

    -- Only adapt the event availability gate. The native offer owns presentation and the
    -- shared purchase prompt, pricing, inventory and stock behavior.
    return scope:NativeShopItem(Utils.merge(props, {
        ItemStates = item,
        OnPurchase = function(amount)
            if peek(item.Purchasable) then
                return props.OnPurchase(amount)
            end
        end
    }))
end
