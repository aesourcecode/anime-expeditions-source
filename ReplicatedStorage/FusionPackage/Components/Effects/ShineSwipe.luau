local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Image = require(Package.Components.Base.Image)
local Components = {
    Image = require(Package.Components.Base.Image)
}

export type Properties = Image.Properties & {
    Lifetime: Fusion.UsedAs<number>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Rotation: Fusion.UsedAs<number>?
}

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

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local goal = scope:Value(0)
    local rotation = props.Rotation or 90

    local alpha = scope:Tween(
        goal,
        scope:Computed(function(use, scope: typeof(scope))
            local lifetime = use(props.Lifetime) or 0.66
            return TweenInfo.new(lifetime, Enum.EasingStyle.Circular)
        end)
    )

    table.insert(
        scope,
        task.delay(0, function()
            goal:set(1)
        end)
    )
    table.insert(
        scope,
        task.delay(peek(props.Lifetime) or 1, function()
            scope:doCleanup()
        end)
    )

    return scope:Image(Utils.merge(props, {
        Rotation = 0,

        [Children] = {
            props[Children],

            scope:New "UICorner" {
                CornerRadius = props.CornerRadius
            },
            scope:New "UIGradient" {
                Color = props.Gradient,
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1),
                    NumberSequenceKeypoint.new(0.5, 0),
                    NumberSequenceKeypoint.new(1, 1)
                }),
                Rotation = rotation,
                Offset = scope:Computed(function(use, scope: typeof(scope))
                    local rotation = use(rotation)
                    local alpha = use(alpha)
                    local offsetVector = OFFSETS[rotation] or Vector2.xAxis
                    return -offsetVector + (offsetVector * alpha * 2)
                end)
            }
        }
    }))
end
