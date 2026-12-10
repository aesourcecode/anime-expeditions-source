local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local VirtualMapScroller = require(Package.Components.Base.VirtualMapScroller)
local Components = {
    Block = require(Package.Components.Base.Block),
    GamepassButton = require(Package.Components.Menu.Store.GamepassButton)
}
type Properties = {
    Layout: VirtualMapScroller.Layout,
    [any]: any
}

return function(props: Properties)
    local function renderItem(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
        local scope = innerScope(scope, Fusion, State, Components)
        local row = scope:KeyOf(props.Layout, index, "Value")
        local rowKeys = scope:StableKeys(row)

        return scope:Block({
            Size = UDim2.new(1, 0, 0, 240),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalFlex = Enum.UIFlexAlignment.Fill,
            Padding = UDim.new(0, 18),

            [Children] = {
                scope:ForPairs(rowKeys, function(use, scope: typeof(scope), columnIndex: number)
                    local product = scope:KeyOf(row, columnIndex)

                    return columnIndex,
                        scope:GamepassButton({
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

    return {
        ItemHeight = 240,
        RenderItem = renderItem,
        -- The scroller attaches the reusable lifecycle before calling this factory.
        RenderReusable = renderItem
    }
end
