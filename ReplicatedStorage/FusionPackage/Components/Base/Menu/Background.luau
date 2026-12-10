local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BorderGlow = require(Package.Components.Decals.BorderGlow)
}

type Properties = {
    Gradient: Fusion.UsedAs<ColorSequence>?,
    BackgroundTransparency: Fusion.UsedAs<number>?,
    BackgroundColor3: Fusion.UsedAs<Color3>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    StrokeThickness: Fusion.UsedAs<number>?,
    HeaderHeight: Fusion.UsedAs<number>?,
    Styling: Fusion.Child?,
    Overlay: Fusion.Child?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return scope:StyledBlock({
        Size = props.Size or UDim2.fromScale(1, 1),
        AutomaticSize = props.AutomaticSize or Enum.AutomaticSize.None,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        ClipsDescendants = props.ClipsDescendants,
        ZIndex = props.ZIndex,

        Content = props[Children],
        Styling = {
            props.Styling
        },
        Overlay = {
            props.Overlay
        },
        [Children] = {
            scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill
            }
        }
    })
end
