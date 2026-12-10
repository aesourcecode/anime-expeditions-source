local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local VirtualMapScroller = require(Package.Components.Base.VirtualMapScroller)
local Components = {
    Block = require(Package.Components.Base.Block),
    BundleButton = require(Package.Components.Menu.Store.BundleButton)
}
type Properties = {
    Layout: VirtualMapScroller.Layout,
    [any]: any
}

return function(props: Properties)
    return {
        ItemHeight = 280,
        RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
            local scope = innerScope(scope, Fusion, State, Components)
            local row = scope:KeyOf(props.Layout, index, "Value")
            local _rowKeys = scope:StableKeys(row)

            return scope:Block({
                Size = UDim2.new(1, 0, 0, 280),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                Padding = UDim.new(0, 18),

                [Children] = {
                    scope:ForPairs({ 1, 2 }, function(use, scope: typeof(scope), columnIndex: number)
                        local product = scope:KeyOf(row, columnIndex)

                        return columnIndex,
                            scope:BundleButton({
                                Size = UDim2.fromScale(1, 1),
                                Asset = product,

                                OnGift = props.OnGift,
                                OnPreview = props.OnPreview,
                                OnPurchase = props.OnPurchase
                            })
                    end)
                }
            })
        end
    }
end
