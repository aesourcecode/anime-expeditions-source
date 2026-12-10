local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Noise = require(Package.Components.Patterns.Noise)
}
export type Properties = StyledBlock.Properties & {
    CornerRadius: Fusion.UsedAs<UDim>?,
    Gradient: Fusion.UsedAs<ColorSequence>?
}
local DefaultProperties: Properties = {
    Theme = "Wood",
    BackgroundColor3 = Colors.White,
    Gradient = Colors.Gradients.GeoBrown,
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:StyledBlock(Utils.merge(props, {
        Styling = {
            props.Styling,

            scope:New "Frame" {
                Size = UDim2.new(1, 0, 1, 0),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0.25,
                ZIndex = -95,

                [Children] = scope:New "UICorner" {
                    CornerRadius = props.CornerRadius
                }
            }
        }
    }))
end
