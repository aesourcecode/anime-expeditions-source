local TweenService = game:GetService("TweenService")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

type Properties = {
    Speed: Fusion.UsedAs<number>?,
    Interval: Fusion.UsedAs<number>?,
    Color: Fusion.UsedAs<ColorSequence>?,
    Rotation: Fusion.UsedAs<number>?,
    StepTime: Fusion.UsedAs<number | false>?
}
local GOAL = {
    [0] = Vector2.xAxis,
    [45] = Vector2.one,
    [90] = Vector2.yAxis,
    [135] = Vector2.new(-1, 1),
    [-90] = -Vector2.yAxis,
    [225] = -Vector2.one,
    [180] = -Vector2.xAxis,
    [315] = Vector2.new(1, -1)
}
local INITIAL = {}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)
    local osClock = scope:OsClock(props.StepTime or 1 / 60)

    return scope:New "UIGradient" {
        Color = props.Color,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.5, 0),
            NumberSequenceKeypoint.new(1, 1)
        }),
        Rotation = props.Rotation,
        Offset = scope:Computed(function(use, scope: typeof(scope))
            local osClock = use(osClock)
            local speed = use(props.Speed) or 1.5
            local interval = use(props.Interval) or 1
            local rotation = use(props.Rotation)

            local alpha = osClock * speed % interval
            local tweenedAlpha = TweenService:GetValue(alpha, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            local progress = tweenedAlpha * 2 - 1
            local initial = INITIAL[rotation] or Vector2.zero
            local goal = GOAL[rotation] or Vector2.xAxis
            return initial:Lerp(goal, progress)
        end)
    }
end
