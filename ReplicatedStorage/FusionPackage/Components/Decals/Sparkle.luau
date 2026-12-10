local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

type Properties = {
    Size: Fusion.UsedAs<UDim2>?,
    Position: Fusion.UsedAs<UDim2>?,
    AnchorPoint: Fusion.UsedAs<Vector2>?,
    ImageColor3: Fusion.UsedAs<Color3>?,
    ImageTransparency: Fusion.UsedAs<number>?,
    UIGradient: UIGradient?,

    MirrorXAxis: boolean?,
    MirrorYAxis: boolean?,
    DirectChildren: Fusion.Child?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    return scope:New "Frame" {
        Size = props.Size or UDim2.fromOffset(80, 80),
        Position = props.Position,
        Rotation = props.Rotation,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = 1,
        ZIndex = props.ZIndex,

        [Children] = {
            props.DirectChildren,

            scope:New "ImageLabel" {
                Size = UDim2.fromScale(1.5, 1.5),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Image = Images.DoubleSparkle_128x,
                ImageColor3 = props.ImageColor3,
                ImageTransparency = props.ImageTransparency,
                ImageRectSize = scope:Computed(function(use, scope: typeof(scope))
                    local mirrorXAxis = use(props.MirrorXAxis)
                    local mirrorYAxis = use(props.MirrorYAxis)
                    local x, y = 320, 320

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
                        x = 320
                    end
                    if mirrorYAxis then
                        y = 320
                    end
                    return Vector2.new(x, y)
                end),
                ScaleType = Enum.ScaleType.Fit,
                ZIndex = -10,

                [Children] = {
                    props[Children]
                }
            }
        }
    }
end
