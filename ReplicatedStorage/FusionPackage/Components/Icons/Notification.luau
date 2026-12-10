local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Icon_26px = require(Package.Components.Icons.Icon_26px)
local Components = {
    Icon_26px = require(Package.Components.Icons.Icon_26px)
}

type Properties = Icon_26px.Properties & {
    IconPosition: Fusion.UsedAs<Vector2>?
}
local DefaultProperties: Properties = {
    Icon = Images.Icons_26px.Notification,
    IconPosition = Vector2.xAxis,
    ImageColor3 = Color3.new(1, 0.1, 0.1),
    ZIndex = 100
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:Icon_26px(Utils.merge(props, {
        Position = scope:Computed(function(use, scope: typeof(scope))
            local iconPosition = use(props.IconPosition) or DefaultProperties.IconPosition
            return UDim2.fromScale(iconPosition.X, iconPosition.Y)
        end),
        AnchorPoint = scope:Computed(function(use, scope: typeof(scope))
            local iconPosition = use(props.IconPosition) or DefaultProperties.IconPosition
            return Vector2.new(0.25 + iconPosition.X * 0.5, 0.25 + iconPosition.Y * 0.5)
        end)
    }))
end
