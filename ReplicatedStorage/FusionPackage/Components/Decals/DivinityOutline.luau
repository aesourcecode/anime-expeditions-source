local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {}

type Properties = {
    Size: Fusion.UsedAs<UDim2>?,
    Position: Fusion.UsedAs<UDim2>?,
    AnchorPoint: Fusion.UsedAs<Vector2>?,
    ImageColor3: Fusion.UsedAs<Color3>?,
    ImageTransparency: Fusion.UsedAs<number>?,
    [any]: any
}
local Parameters = {
    Width = 520,
    Height = 320
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return scope:New "Frame" {
        Size = props.Size or UDim2.fromOffset(Parameters.Width, Parameters.Height),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Rotation = props.Rotation,
        BackgroundTransparency = 1,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        [Children] = {
            scope:New "UIAspectRatioConstraint" {
                AspectRatio = Parameters.Width / Parameters.Height
            },
            scope:New "ImageLabel" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Image = "rbxassetid://125972137621705",
                ImageColor3 = props.ImageColor3,
                ImageTransparency = props.ImageTransparency,
                ScaleType = Enum.ScaleType.Fit,

                [Children] = props[Children]
            }
        }
    }
end
