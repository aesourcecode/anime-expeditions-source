local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local VirtualMapScroller = require(Package.Components.Base.VirtualMapScroller)
local Components = {
    ProductButton = require(Package.Components.Menu.Store.ProductButton)
}
type Properties = {
    Layout: VirtualMapScroller.Layout,
    [any]: any
}

return function(props: Properties)
    return {
        ItemHeight = 240,
        RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
            local scope = innerScope(scope, Fusion, State, Components)
            local product = scope:KeyOf(props.Layout, index, "Value")

            return scope:ProductButton({
                Size = UDim2.new(1, 0, 0, 240),
                Asset = product,

                OnGift = props.OnGift,
                OnPreview = props.OnPreview,
                OnPurchase = props.OnPurchase
            })
        end
    }
end
