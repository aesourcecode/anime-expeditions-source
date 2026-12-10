local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Frame = require(Package.Components.Base.Frame),
    UICorner = require(Package.Components.Base.UICorner)
}

type Properties = {
    BackgroundColor3: Fusion.UsedAs<Color3>?,
    BackgroundTransparency: Fusion.UsedAs<number>?,
    TransparencyGradient: Fusion.UsedAs<NumberSequence>?,

    CornerRadius: Fusion.UsedAs<UDim>?,
    BottomLeftRadius: Fusion.UsedAs<UDim>?,
    BottomRightRadius: Fusion.UsedAs<UDim>?,
    TopLeftRadius: Fusion.UsedAs<UDim>?,
    TopRightRadius: Fusion.UsedAs<UDim>?,
    [any]: any
}
local DefaultProperties = {
    BackgroundColor3 = Colors.DarkerGray,
    BackgroundTransparency = 0.25,
    CornerRadius = Constants.CornerRadius.Block
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return {
        scope:Frame({
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = props.BackgroundColor3,
            BackgroundTransparency = props.BackgroundTransparency,

            [Children] = {
                scope:UICorner(props),

                scope:New "UIGradient" {
                    Transparency = props.TransparencyGradient
                }
            }
        })
    }
end
