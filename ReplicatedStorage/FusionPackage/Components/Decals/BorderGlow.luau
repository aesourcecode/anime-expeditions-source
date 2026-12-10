local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

type Properties = {
    Size: Fusion.UsedAs<UDim2>?,
    ImageColor3: Fusion.UsedAs<Color3>?,
    ImageTransparency: Fusion.UsedAs<number>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    return scope:New "ImageLabel" {
        Size = props.Size or UDim2.new(1, 128, 1, 128),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Image = "rbxassetid://107375820802756",
        ImageTransparency = props.ImageTransparency,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(80, 80, 80, 80),
        ZIndex = props.ZIndex,

        [Children] = {
            props[Children]
        }
    }
end
