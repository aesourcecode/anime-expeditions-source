local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local OFFSETS = {
    [0] = Vector2.xAxis,
    [45] = Vector2.one,
    [90] = Vector2.yAxis,
    [135] = Vector2.new(-1, 1),
    [-90] = -Vector2.yAxis,
    [225] = -Vector2.one,
    [180] = -Vector2.xAxis,
    [315] = Vector2.new(1, -1)
}

type Properties = {
    Gradient: Fusion.UsedAs<ColorSequence?>,
    Rotation: Fusion.UsedAs<number>?,
    Lifetime: Fusion.UsedAs<number>?,
    Delay: Fusion.UsedAs<number>?
}
local DefaultPropreties: Properties = {
    Rotation = 90,
    Lifetime = 1
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)
    local props = Utils.merge(DefaultPropreties, props)

    local alpha = scope:TweenIntro(
        scope:Computed(function(use, scope: typeof(scope))
            local lifetime = use(props.Lifetime) or 1
            return TweenInfo.new(lifetime, Enum.EasingStyle.Circular)
        end),
        props.Delay
    )

    return scope:New "UIGradient" {
        Color = props.Gradient,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.5, 0),
            NumberSequenceKeypoint.new(1, 1)
        }),
        Rotation = props.Rotation,
        Offset = scope:Computed(function(use, scope: typeof(scope))
            local rotation = use(props.Rotation)
            local alpha = use(alpha)
            local offsetVector = OFFSETS[rotation] or Vector2.xAxis
            return -offsetVector + (offsetVector * alpha * 2)
        end)
    }
end
