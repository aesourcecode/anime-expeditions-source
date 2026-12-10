local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local StyledBaseScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase)
local VirtualScroller = require(Package.Components.Base.VirtualScroller)
local Components = {
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledBaseScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    CanScroll = require(Package.Components.Processors.CanScroll)
}

export type Properties = VirtualScroller.Properties & StyledBaseScrollingFrame.Properties & {
    ItemWidth: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    ScrollingDirection = Enum.ScrollingDirection.Y,
    ScrollBarThickness = 10,
    ScrollBarInset = UDim.new(0, 4),
    ItemHeight = 100,

    PaddingLeft = UDim.new(0, 12),
    PaddingRight = UDim.new(0, 12),
    PaddingTop = UDim.new(0, 12),
    PaddingBottom = UDim.new(0, 12),

    ScrollingFrameConstructor = Components.VirtualScroller
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, Components)
    local props = Utils.merge(DefaultProperties, props)

    local scrollingFrame = props.ScrollingFrame or scope:Value()
    local canScrollState = scope:CanScroll(scrollingFrame)
    local canScrollOutput = props.CanScroll or scope:Value(false)
    local canScroll = scope:Or(canScrollState, canScrollOutput)

    local widthPaddingA = scope:Switch(props.ScrollingDirection)({
        [Enum.ScrollingDirection.Y] = props.PaddingTop,
        [Enum.ScrollingDirection.X] = props.PaddingLeft
    })
    local widthPaddingB = scope:Switch(props.ScrollingDirection)({
        [Enum.ScrollingDirection.Y] = props.PaddingBottom,
        [Enum.ScrollingDirection.X] = props.PaddingRight
    })
    local defaultSize = scope:Switch(props.ScrollingDirection)({
        [Enum.ScrollingDirection.Y] = UDim2.fromScale(0, 1),
        [Enum.ScrollingDirection.X] = UDim2.fromScale(1, 0)
    })

    return scope:StyledBaseScrollingFrame(Utils.merge(props, {
        ScrollingFrame = scrollingFrame,
        CanScroll = canScrollOutput,
        Size = scope:Computed(function(use, scope: typeof(scope))
            local scrollingDirection = use(props.ScrollingDirection)
            local itemHeight = use(props.ItemHeight) or 1
            local itemWidth = use(props.ItemWidth) or itemHeight
            local baseSize = use(props.Size) or use(defaultSize)
            local canScroll = use(canScroll)

            local widthPaddingA, widthPaddingB = use(widthPaddingA), use(widthPaddingB)
            if canScroll then
                local scrollBarThickness = use(props.ScrollBarThickness)
                local scrollBarInset = use(props.ScrollBarInset)
                widthPaddingA += scrollBarInset
                widthPaddingB = UDim.new(widthPaddingB.Scale, widthPaddingB.Offset + scrollBarThickness)
            end

            local widthScale, widthOffset
            if scrollingDirection == Enum.ScrollingDirection.Y then
                widthScale, widthOffset = baseSize.X.Scale, baseSize.X.Offset
            else
                widthScale, widthOffset = baseSize.Y.Scale, baseSize.Y.Offset
            end
            if widthScale == 0 and widthOffset == 0 then
                widthScale = widthPaddingA.Scale + widthPaddingB.Scale
                widthOffset = itemWidth + widthPaddingA.Offset + widthPaddingB.Offset
            end

            if scrollingDirection == Enum.ScrollingDirection.Y then
                return UDim2.new(widthScale, widthOffset, baseSize.Y.Scale, baseSize.Y.Offset)
            end
            return UDim2.new(baseSize.X.Scale, baseSize.X.Offset, widthScale, widthOffset)
        end)
    }))
end
