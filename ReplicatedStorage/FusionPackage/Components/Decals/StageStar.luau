local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    ShineSwipe = require(Package.Components.Effects.ShineSwipe)
}

type Properties = {
    Size: Fusion.UsedAs<UDim2>?,
    Position: Fusion.UsedAs<UDim2>?,
    AnchorPoint: Fusion.UsedAs<Vector2>?,
    ImageTransparency: Fusion.UsedAs<number>?,
    Filled: Fusion.UsedAs<boolean>?,
    [any]: any
}

local Parameters = {
    Filled = "rbxassetid://99792700995550",
    Empty = "rbxassetid://117699824796172"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return scope:New "Frame" {
        Size = props.Size or UDim2.fromOffset(32, 32),
        Position = props.Position,
        Rotation = props.Rotation,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = 1,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        [Children] = scope:New "ImageLabel" {
            Size = UDim2.fromScale(72 / 48, 72 / 48),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Image = scope:Switch(props.Filled)({
                Default = Parameters.Empty,
                [true] = Parameters.Filled
            }),
            ImageTransparency = props.ImageTransparency,

            [Children] = {
                props[Children]
            }
        }
    }
end
