--!optimize 2

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)

local innerScope = Fusion.innerScope

type Properties = {}

return function(
    scope: Fusion.Scope<typeof(Fusion)>,
    input: Fusion.UsedAs<ScrollingFrame?>,
    scrollingDirection: Fusion.UsedAs<Enum.ScrollingDirection>?,
    deviceScale: Fusion.UsedAs<number>?
)
    local scope = innerScope(scope, State)

    local deviceScale = deviceScale or scope:DeviceScale()
    local scrollingFrame = scope:Fallback(scope:ChildOfClass(input, "ScrollingFrame"), input)
    local uiPadding = scope:ChildOf(scrollingFrame, "UIPadding")
    local uiListLayout = scope:ChildOf(scrollingFrame, "UIListLayout")

    local scrollingDirection = scrollingDirection or scope:PropertyOf(scrollingFrame, "ScrollingDirection")
    local contentSize = scope:PropertyOf(uiListLayout, "AbsoluteContentSize")
    local paddingLeft = scope:PropertyOf(uiPadding, "PaddingLeft")
    local paddingRight = scope:PropertyOf(uiPadding, "PaddingRight")
    local paddingTop = scope:PropertyOf(uiPadding, "PaddingTop")
    local paddingBottom = scope:PropertyOf(uiPadding, "PaddingBottom")

    local rawAxis = scope:KeyOf(scrollingDirection, "Name")
    local axis = scope:Switch(rawAxis)({
        Default = rawAxis,
        XY = "Y"
    })
    local contentOffset = scope:KeyOf(contentSize, axis)

    local minPadding = scope:Switch(scrollingDirection)({
        [Enum.ScrollingDirection.X] = paddingLeft,
        [Enum.ScrollingDirection.Y] = paddingTop
    })
    local maxPadding = scope:Switch(scrollingDirection)({
        [Enum.ScrollingDirection.X] = paddingRight,
        [Enum.ScrollingDirection.Y] = paddingBottom
    })

    return scope:Computed(function(use, scope: typeof(scope))
        local minPadding = use(minPadding) or UDim.new()
        local maxPadding = use(maxPadding) or UDim.new()
        local contentOffset = use(contentOffset) or 0
        local deviceScale = use(deviceScale)

        contentOffset *= (1 + minPadding.Scale + maxPadding.Scale)
        contentOffset += minPadding.Offset + maxPadding.Offset
        return contentOffset / deviceScale
    end)
end
