local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
local Components = {
    Block = require(Package.Components.Base.Block),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    StyledTextLabel = StyledTextLabel
}

type Properties = StyledTextLabel.Properties & {
    Item: Fusion.UsedAs<string>?,
    IconSize: Fusion.UsedAs<UDim2>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local textSize = props.TextSize or Constants.TextDefaults.TextSize

    return scope:Block({
        Size = props.Size,
        AutomaticSize = props.AutomaticSize,
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        LayoutOrder = props.LayoutOrder,
        Padding = UDim.new(0, 4),

        [Children] = {
            props[Children],

            scope:StyledTextLabel(Utils.merge(props, {
                Size = UDim2.new(),
                AutomaticSize = Enum.AutomaticSize.XY,
                LayoutOrder = 0
            })),

            scope:AssetIcon({
                Size = props.IconSize or UDim2.fromOffset(32, 32),
                Asset = props.Item
            })
        }
    })
end
