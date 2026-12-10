local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Image = require(Package.Components.Base.Image)
local Components = {
    Image = require(Package.Components.Base.Image)
}
type Properties = Image.Properties & {
    Value: Fusion.UsedAs<number>?,
    Detailed: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(240, 24),
    BackgroundTransparency = 1,
    Image = "rbxassetid://103680021546783",
    ImageColor3 = Colors.DeepRed,
    ImageRectSize = Vector2.new(960, 96),
    ScaleType = Enum.ScaleType.Crop,
    Value = 1
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local valueSpring = scope:Spring(props.Value, 12)

    return scope:Image(Utils.merge(props, {
        Size = scope:Computed(function(use, scope: typeof(scope))
            local size = use(props.Size) or DefaultProperties.Size
            local value = if use(props.Detailed) then use(valueSpring) else use(props.Value)
            local xOffset, xScale = size.X.Offset, size.X.Scale
            return UDim2.new(xScale * value, xOffset * value, size.Y.Scale, size.Y.Offset)
        end),
        ImageRectOffset = scope:Computed(function(use, scope: typeof(scope))
            local value = if use(props.Detailed) then use(valueSpring) else use(props.Value)
            local width = props.ImageRectSize.X
            return Vector2.new(-width * (1 - value), 0)
        end)
    }))
end
