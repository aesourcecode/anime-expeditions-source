local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

type Properties = StyledBlock.Properties & StyledTextLabel.Properties & {}
local DefaultProperties: Properties = {
    BackgroundTransparency = 0.25,
    BackgroundColor3 = Colors.Black,

    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 12),
    CornerRadius = UDim.new(0, 6)
}

return function(scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:StyledBlock(Utils.merge(props, {
        BackgroundTransparency = 1,

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12),
                PaddingTop = UDim.new(0, 6),
                PaddingBottom = UDim.new(0, 6)
            },
            scope:StyledTextLabel(Utils.merge(props, {
                Size = UDim2.new(),
                AutomaticSize = Enum.AutomaticSize.XY,
                BackgroundTransparency = 1
            }))
        },
        Styling = scope:Frame(Utils.merge(props, {
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,

            [Children] = scope:New "UICorner" {
                CornerRadius = props.CornerRadius
            }
        }))
    }))
end
