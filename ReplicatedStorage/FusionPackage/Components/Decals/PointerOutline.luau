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
    MirrorXAxis: boolean?,
    MirrorYAxis: boolean?,
    [any]: any
}
local Parameters = {
    Width = 320,
    Height = 500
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
                Image = "rbxassetid://81628838396409",
                ImageColor3 = props.ImageColor3,
                ImageTransparency = props.ImageTransparency,
                ImageRectSize = scope:Computed(function(use, scope: typeof(scope))
                    local mirrorXAxis = use(props.MirrorXAxis)
                    local mirrorYAxis = use(props.MirrorYAxis)
                    local x, y = Parameters.Width, Parameters.Height

                    if mirrorXAxis then
                        x *= -1
                    end
                    if mirrorYAxis then
                        y *= -1
                    end
                    return Vector2.new(x, y)
                end),
                ImageRectOffset = scope:Computed(function(use, scope: typeof(scope))
                    local mirrorXAxis = use(props.MirrorXAxis)
                    local mirrorYAxis = use(props.MirrorYAxis)
                    local x, y = 0, 0

                    if mirrorXAxis then
                        x = Parameters.Width
                    end
                    if mirrorYAxis then
                        y = Parameters.Height
                    end
                    return Vector2.new(x, y)
                end),
                ScaleType = Enum.ScaleType.Fit,

                [Children] = props[Children]
            }
        }
    }
end
