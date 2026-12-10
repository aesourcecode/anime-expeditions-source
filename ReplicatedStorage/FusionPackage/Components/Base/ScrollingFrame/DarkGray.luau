local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase)
local ThemedBlock = require(Package.Components.Base.StyledBlock.Themed)
local Components = {
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    CanScroll = require(Package.Components.Processors.CanScroll)
}

export type Properties = StyledScrollingFrame.Properties & ThemedBlock.Properties & {
    ScrollBarBackgroundColor3: Fusion.UsedAs<Color3>?,
    ScrollBarBackgroundTransparency: Fusion.UsedAs<Color3>?,
    Gradient: Fusion.UsedAs<ColorSequence>?
}
local DefaultProperties: Properties = {
    ScrollBarThickness = 10,
    ScrollBarImageColor3 = Colors.Black,
    ScrollBarBackgroundColor3 = Colors.DarkGray,
    ScrollBarInset = UDim.new(0, 4),
    ScrollingDirection = Enum.ScrollingDirection.Y,
    CornerRadius = UDim.new(0, 8),

    PaddingLeft = UDim.new(0, 12),
    PaddingRight = UDim.new(0, 12),
    PaddingTop = UDim.new(0, 12),
    PaddingBottom = UDim.new(0, 12),

    Theme = "DarkGray",
    StyledBlockConstructor = Components.ThemedBlock
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- Styling
    local scrollingFrame = props.ScrollingFrame or scope:Value()
    local canScrollState = scope:CanScroll(scrollingFrame, props.ScrollingDirection)
    local canScrollOutput = props.CanScroll or scope:Value(false)
    local canScroll = scope:Or(canScrollState, canScrollOutput)

    return scope:StyledScrollingFrame(Utils.merge(props, {
        ScrollBarImageColor3 = scope:Fallback(
            scope:KeyOf(props.Gradient, "Keypoints", 1, "Value"),
            props.ScrollBarImageColor3
        ),
        ScrollingFrame = scrollingFrame,
        CanScroll = canScrollOutput,

        Styling = {
            props.Styling,

            ScrollBarStyling = scope:Computed(function(use, scope: typeof(scope))
                if use(canScroll) then
                    return scope:RoundFrame({
                        Size = scope:Computed(function(use, scope: typeof(scope))
                            local scrollingDirection = use(props.ScrollingDirection)
                            local scrollBarThickness = use(props.ScrollBarThickness)
                            local scrollBarInset = use(props.ScrollBarInset)
                            local a = UDim.new(0, scrollBarThickness)
                            local b = UDim.new(1, 0)

                            if scrollingDirection == Enum.ScrollingDirection.Y then
                                return UDim2.new(a + scrollBarInset + scrollBarInset, b)
                            end
                            return UDim2.new(b, a + scrollBarInset + scrollBarInset)
                        end),
                        Position = scope:Switch(props.ScrollingDirection)({
                            [Enum.ScrollingDirection.X] = UDim2.fromScale(0, 1),
                            [Enum.ScrollingDirection.Y] = UDim2.fromScale(1, 0)
                        }),
                        AnchorPoint = scope:Switch(props.ScrollingDirection)({
                            [Enum.ScrollingDirection.X] = Vector2.yAxis,
                            [Enum.ScrollingDirection.Y] = Vector2.xAxis
                        }),
                        BackgroundColor3 = props.ScrollBarBackgroundColor3,
                        BackgroundTransparency = props.ScrollBarBackgroundTransparency,
                        CornerRadius = props.CornerRadius,
                        CornerPosition = scope:Switch(props.ScrollingDirection)({
                            [Enum.ScrollingDirection.X] = Vector2.new(0.5, 1),
                            [Enum.ScrollingDirection.Y] = Vector2.new(1, 0.5)
                        }),

                        [Children] = scope:New "UIGradient" {
                            Color = props.Gradient,
                            Rotation = 90
                        }
                    })
                end
            end)
        }
    }))
end
