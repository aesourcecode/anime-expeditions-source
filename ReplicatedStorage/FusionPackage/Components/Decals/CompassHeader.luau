local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Image = require(Package.Components.Base.Image),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe)
}

type Properties = {
    Size: Fusion.UsedAs<UDim2>?,
    Position: Fusion.UsedAs<UDim2>?,
    AnchorPoint: Fusion.UsedAs<Vector2>?,
    ImageColor3: Fusion.UsedAs<Color3>?,
    ImageTransparency: Fusion.UsedAs<number>?,
    ImageGradient: Fusion.UsedAs<ColorSequence>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return scope:New "Frame" {
        Size = props.Size or UDim2.fromOffset(64, 64),
        Position = props.Position,
        Rotation = props.Rotation,
        BackgroundTransparency = 1,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        [Children] = {
            props[Children],

            scope:Image({
                Size = UDim2.fromScale(120 / 64, 120 / 64),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Image = "rbxassetid://122483532925198",
                ImageColor3 = props.ImageColor3,
                ImageTransparency = props.ImageTransparency,
                ImageGradient = props.ImageGradient,
                GradientRotation = props.GradientRotation
            })
        }
    }
end
