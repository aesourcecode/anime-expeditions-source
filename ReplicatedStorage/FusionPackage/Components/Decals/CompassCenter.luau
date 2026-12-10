local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Parameters = {
    ImageSize = Vector2.new(144, 144),
    Size = UDim2.fromOffset(72, 72)
}

type Properties = {
    Size: Fusion.UsedAs<UDim2>?,
    Position: Fusion.UsedAs<UDim2>?,
    AnchorPoint: Fusion.UsedAs<Vector2>?,
    ImageColor3: Fusion.UsedAs<Color3>?,
    ImageTransparency: Fusion.UsedAs<number>?,
    MirrorXAxis: boolean?,
    MirrorYAxis: boolean?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    return scope:New "ImageLabel" {
        Size = props.Size or Parameters.Size,
        Position = props.Position,
        Rotation = props.Rotation,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = 1,
        Image = "rbxassetid://120309330454903",
        ImageColor3 = props.ImageColor3,
        ImageTransparency = props.ImageTransparency,
        ScaleType = Enum.ScaleType.Fit,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        [Children] = {
            scope:New "UIAspectRatioConstraint" {
                AspectRatio = Parameters.ImageSize.X / Parameters.ImageSize.Y
            },
            props[Children]
        }
    }
end
