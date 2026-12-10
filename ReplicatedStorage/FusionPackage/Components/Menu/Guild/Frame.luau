local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Frame = require(Package.Components.Base.Frame),
    Stroke = require(Package.Components.Base.Stroke)
}

export type Properties = {
    Size: Fusion.UsedAs<UDim2>?,
    Position: Fusion.UsedAs<UDim2>?,
    AnchorPoint: Fusion.UsedAs<Vector2>?,
    BackgroundColor3: Fusion.UsedAs<Color3>?,
    BackgroundTransparency: Fusion.UsedAs<number>?,
    LayoutOrder: Fusion.UsedAs<number>?,
    ZIndex: Fusion.UsedAs<number>?,
    CornerRadius: Fusion.UsedAs<UDim>?,

    StrokeColor3: Fusion.UsedAs<Color3>?,
    StrokeTransparency: Fusion.UsedAs<number>?,
    StrokeThickness: Fusion.UsedAs<number>?,
    StrokeInset: Fusion.UsedAs<number>?,
    [any]: any
}
local DefaultProperties = {
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Colors.DarkerGray,
    BackgroundTransparency = 0,
    CornerRadius = UDim.new(0, 8),

    StrokeColor3 = Colors.DarkGray,
    StrokeTransparency = 0.5,
    StrokeThickness = 2,
    StrokeInset = 2
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:Frame(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:New "UICorner" {
                CornerRadius = props.CornerRadius
            },
            scope:Stroke({
                Thickness = props.StrokeThickness,
                Inset = props.StrokeThickness,
                Transparency = props.StrokeTransparency,
                Color = props.StrokeColor3,
                CornerRadius = props.CornerRadius,
                ZIndex = 1000
            })
        }
    }))
end
