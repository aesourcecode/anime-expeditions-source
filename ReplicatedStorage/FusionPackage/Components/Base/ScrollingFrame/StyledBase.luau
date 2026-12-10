local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local Out = Fusion.Out
local innerScope = Fusion.innerScope

local ScrollingFrame = require(Package.Components.Base.ScrollingFrame)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ScrollingFrame = require(Package.Components.Base.ScrollingFrame),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    CanScroll = require(Package.Components.Processors.CanScroll),
    ContentSize = require(Package.Components.Processors.ContentSize)
}

export type Properties = {
    Active: index<StyledBlock.Properties, "Active">,
    AnchorPoint: index<StyledBlock.Properties, "AnchorPoint">,
    AutomaticCanvasSize: index<ScrollingFrame.Properties, "AutomaticCanvasSize">,
    AutomaticSize: index<StyledBlock.Properties, "AutomaticSize">,
    BackgroundColor3: index<StyledBlock.Properties, "BackgroundColor3">,
    BackgroundTransparency: index<StyledBlock.Properties, "BackgroundTransparency">,
    CanScroll: Fusion.Value<ScrollingFrame>?,
    CanvasPosition: index<ScrollingFrame.Properties, "CanvasPosition">,
    CanvasSize: index<ScrollingFrame.Properties, "CanvasSize">,
    ClipsDescendants: index<StyledBlock.Properties, "ClipsDescendants">,
    Content: index<StyledBlock.Properties, "Content">,
    CornerRadius: index<StyledBlock.Properties, "CornerRadius">,
    FillDirection: index<StyledBlock.Properties, "FillDirection">,
    ForcedSize: Fusion.UsedAs<UDim2>?,
    HorizontalAlignment: index<StyledBlock.Properties, "HorizontalAlignment">,
    HorizontalFlex: index<StyledBlock.Properties, "HorizontalFlex">,
    HorizontalScrollBarInset: index<ScrollingFrame.Properties, "HorizontalScrollBarInset">,
    InactiveScrollingDirection: Fusion.UsedAs<Enum.ScrollingDirection>?,
    Interactable: index<StyledBlock.Properties, "Interactable">,
    Intro: Fusion.UsedAs<number>?,
    ItemLineAlignment: index<StyledBlock.Properties, "ItemLineAlignment">,
    LayoutOrder: index<StyledBlock.Properties, "LayoutOrder">,
    MinimumContentSize: Fusion.UsedAs<number>?,
    Overlay: index<StyledBlock.Properties, "Overlay">,
    Padding: index<StyledBlock.Properties, "Padding">,
    PaddingBottom: Fusion.UsedAs<UDim>?,
    PaddingLeft: Fusion.UsedAs<UDim>?,
    PaddingRight: Fusion.UsedAs<UDim>?,
    PaddingTop: Fusion.UsedAs<UDim>?,
    Position: index<StyledBlock.Properties, "Position">,
    Rotation: index<StyledBlock.Properties, "Rotation">,
    ScrollBarImageColor3: index<ScrollingFrame.Properties, "ScrollBarImageColor3">,
    ScrollBarImageTransparency: index<ScrollingFrame.Properties, "ScrollBarImageTransparency">,
    ScrollBarInset: index<ScrollingFrame.Properties, "ScrollBarInset">,
    ScrollBarThickness: index<ScrollingFrame.Properties, "ScrollBarThickness">,
    ScrollingDirection: index<ScrollingFrame.Properties, "ScrollingDirection">,
    ScrollingEnabled: index<ScrollingFrame.Properties, "ScrollingEnabled">,
    ScrollingFrame: Fusion.Value<ScrollingFrame>?,
    ScrollingFrameConstructor: typeof(ScrollingFrame)?,
    Size: index<StyledBlock.Properties, "Size">,
    SortOrder: index<StyledBlock.Properties, "SortOrder">,
    StyledBlockConstructor: typeof(StyledBlock)?,
    Styling: index<StyledBlock.Properties, "Styling">,
    UIScale: index<ScrollingFrame.Properties, "UIScale">,
    VerticalAlignment: index<StyledBlock.Properties, "VerticalAlignment">,
    VerticalFlex: index<StyledBlock.Properties, "VerticalFlex">,
    VerticalScrollBarInset: index<ScrollingFrame.Properties, "VerticalScrollBarInset">,
    VerticalScrollBarPosition: index<ScrollingFrame.Properties, "VerticalScrollBarPosition">,
    Visible: index<StyledBlock.Properties, "Visible">,
    Wraps: index<StyledBlock.Properties, "Wraps">,
    ZIndex: index<StyledBlock.Properties, "ZIndex">,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollBarImageTransparency = 0,
    ScrollBarThickness = 10,
    ScrollBarImageColor3 = Colors.White,
    ScrollBarInset = UDim.new(0, 4),
    ScrollingDirection = Enum.ScrollingDirection.Y,
    ScrollingEnabled = true,
    VerticalScrollBarPosition = Enum.VerticalScrollBarPosition.Right,

    PaddingLeft = UDim.new(),
    PaddingRight = UDim.new(),
    PaddingTop = UDim.new(),
    PaddingBottom = UDim.new(),

    ScrollingFrameConstructor = Components.ScrollingFrame,
    StyledBlockConstructor = Components.StyledBlock
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local ScrollingFrame = props.ScrollingFrameConstructor
    local StyledBlock = props.StyledBlockConstructor
    local inactiveScrollingDirection = scope:Fallback(props.InactiveScrollingDirection, props.ScrollingDirection)

    -- Styling
    local intro = props.Intro or scope:Intro(12)
    local deviceScale = props.UIScale or scope:DeviceScale()
    local scrollingFrame = props.ScrollingFrame or scope:Value()
    local contentSize = scope:ContentSize(scrollingFrame, props.ScrollingDirection, deviceScale)
    local canScrollState = scope:CanScroll(scrollingFrame, props.ScrollingDirection, deviceScale)
    local canScrollOutput = props.CanScroll or scope:Value(false)
    local canScroll = scope:Or(canScrollState, canScrollOutput)

    return StyledBlock(
        scope,
        Utils.merge(props, {
            HorizontalAlignment = Enum.HorizontalAlignment.Left,
            VerticalAlignment = Enum.VerticalAlignment.Top,

            Content = {
                scope:Computed(function(use, scope: typeof(scope))
                    local ScrollingFrame = use(ScrollingFrame)
                    if not ScrollingFrame then
                        return
                    end

                    -- Size Handler
                    local absoluteContentSize = props[Out("AbsoluteContentSize")] or scope:Value()

                    local paddingTop = scope:Switch(props.ScrollingDirection)({
                        [Enum.ScrollingDirection.X] = props.PaddingTop,
                        [Enum.ScrollingDirection.Y] = scope:Lerp(
                            scope:Computed(function(use, scope: typeof(scope))
                                local padding = use(props.PaddingTop) or UDim.new()
                                return padding + UDim.new(0, 48)
                            end),
                            props.PaddingTop,
                            intro
                        )
                    })
                    local paddingBottom = scope:Switch(props.ScrollingDirection)({
                        [Enum.ScrollingDirection.Y] = props.PaddingBottom,
                        [Enum.ScrollingDirection.X] = scope:Switch(canScroll)({
                            Default = props.PaddingBottom,
                            [true] = scope:Computed(function(use, scope: typeof(scope))
                                local scrollBarThickness = use(props.ScrollBarThickness)
                                local scrollBarInset = use(props.ScrollBarInset)
                                local padding = use(props.PaddingBottom) or UDim.new()
                                return UDim.new(padding.Scale, padding.Offset + scrollBarThickness)
                                    + scrollBarInset
                                    + scrollBarInset
                            end)
                        })
                    })
                    local paddingLeft = scope:Switch(props.ScrollingDirection)({
                        [Enum.ScrollingDirection.Y] = scope:Computed(function(use)
                            local padding = use(props.PaddingLeft) or UDim.new()
                            local canScroll = use(canScroll)
                            if not canScroll then
                                return padding
                            end

                            local verticalScrollBarPosition = use(props.VerticalScrollBarPosition)
                            if verticalScrollBarPosition ~= Enum.VerticalScrollBarPosition.Left then
                                return padding
                            end

                            local scrollBarThickness = use(props.ScrollBarThickness)
                            local scrollBarInset = use(props.ScrollBarInset)
                            return UDim.new(padding.Scale, padding.Offset + scrollBarThickness)
                                + scrollBarInset
                                + scrollBarInset
                        end),
                        [Enum.ScrollingDirection.X] = scope:Lerp(
                            scope:Computed(function(use, scope: typeof(scope))
                                local padding = use(props.PaddingLeft) or UDim.new()
                                return padding + UDim.new(0, 48)
                            end),
                            props.PaddingLeft,
                            intro
                        )
                    })
                    local paddingRight = scope:Switch(props.ScrollingDirection)({
                        [Enum.ScrollingDirection.X] = props.PaddingRight,
                        [Enum.ScrollingDirection.Y] = scope:Computed(function(use)
                            local padding = use(props.PaddingRight) or UDim.new()
                            local canScroll = use(canScroll)
                            if not canScroll then
                                return padding
                            end

                            local verticalScrollBarPosition = use(props.VerticalScrollBarPosition)
                            if verticalScrollBarPosition ~= Enum.VerticalScrollBarPosition.Right then
                                return padding
                            end

                            local scrollBarThickness = use(props.ScrollBarThickness)
                            local scrollBarInset = use(props.ScrollBarInset)
                            return UDim.new(padding.Scale, padding.Offset + scrollBarThickness)
                                + scrollBarInset
                                + scrollBarInset
                        end)
                    })

                    return scrollingFrame:set(ScrollingFrame(
                        scope,
                        Utils.merge(props, {
                            Size = scope:Computed(function(use)
                                -- If AutomaticSize enabled, mimic behavior using
                                -- AbsoluteContentSize
                                local automaticSize = use(props.AutomaticSize) or Enum.AutomaticSize.None
                                if automaticSize ~= Enum.AutomaticSize.None then
                                    local absoluteContentSize = use(absoluteContentSize) or Vector2.one
                                    local scrollingDirection = use(props.ScrollingDirection)
                                    local scrollBarInset = use(props.ScrollBarInset)
                                    local deviceScale = use(deviceScale)
                                    local size = UDim.new(1, 0)

                                    local minPadding, maxPadding
                                    if scrollingDirection == Enum.ScrollingDirection.X then
                                        minPadding, maxPadding = use(paddingTop), use(paddingBottom)
                                    else
                                        minPadding, maxPadding = use(paddingLeft), use(paddingRight)
                                    end

                                    if scrollingDirection == Enum.ScrollingDirection.Y then
                                        return UDim2.new(
                                            UDim.new(0, absoluteContentSize.X / deviceScale)
                                                + scrollBarInset
                                                + minPadding
                                                + maxPadding,
                                            size
                                        )
                                    end
                                    return UDim2.new(
                                        size,
                                        UDim.new(0, absoluteContentSize.Y / deviceScale)
                                            + scrollBarInset
                                            + minPadding
                                            + maxPadding
                                    )
                                end
                                -- If CanScroll, inset contents to leave space for
                                -- ScrollBarThickness
                                if use(canScroll) then
                                    local scrollingDirection = use(props.ScrollingDirection)
                                    local scrollBarInset = use(props.ScrollBarInset)
                                    local size = UDim.new(1, 0)

                                    if scrollingDirection == Enum.ScrollingDirection.Y then
                                        return UDim2.new(size - scrollBarInset, size)
                                    end
                                    return UDim2.new(size, size - scrollBarInset)
                                end
                                return UDim2.fromScale(1, 1)
                            end),
                            AutomaticCanvasSize = Enum.AutomaticSize.None,
                            CanvasSize = props.CanvasSize
                                or scope:Computed(function(use)
                                    if use(props.AutomaticCanvasSize) == Enum.AutomaticSize.None then
                                        return use(props.CanvasSize)
                                    end

                                    local contentSize = use(contentSize) or 0
                                    local deviceScale = use(deviceScale)
                                    local minimumContentSize = use(props.MinimumContentSize)
                                    if minimumContentSize then
                                        contentSize = math.max(contentSize, minimumContentSize :: number)
                                    end

                                    local scrollingDirection = use(props.ScrollingDirection)
                                    local secondary = UDim.new(1, 0)
                                    local primary = UDim.new(0, contentSize)

                                    if scrollingDirection == Enum.ScrollingDirection.Y then
                                        return UDim2.new(secondary, primary)
                                    end
                                    return UDim2.new(primary, secondary)
                                end),
                            AutomaticSize = Enum.AutomaticSize.None,
                            BackgroundTransparency = 1,
                            ScrollBarThickness = scope:Switch(canScroll)({
                                Default = props.ScrollBarThickness,
                                [false] = 0
                            }),
                            ScrollBarImageTransparency = scope:Switch(canScroll)({
                                Default = props.ScrollBarImageTransparency,
                                [false] = 1
                            }),
                            ScrollingDirection = scope:Switch(canScroll)({
                                Default = props.ScrollingDirection,
                                [false] = inactiveScrollingDirection
                            }),
                            ScrollBarInset = scope:Computed(function(use, scope: typeof(scope))
                                local scrollBarInset = use(props.ScrollBarInset)
                                return scrollBarInset + scrollBarInset
                            end),
                            CanScroll = canScrollOutput,
                            ScrollingEnabled = scope:And(props.ScrollingEnabled, canScroll),

                            [Out("AbsoluteContentSize")] = absoluteContentSize,

                            [Children] = {
                                scope:New "UIPadding" {
                                    PaddingTop = paddingTop,
                                    PaddingBottom = paddingBottom,
                                    PaddingLeft = paddingLeft,
                                    PaddingRight = paddingRight,

                                    [Out("PaddingRight")] = props[Out("PaddingRight")],
                                    [Out("PaddingBottom")] = props[Out("PaddingBottom")]
                                },
                                props.Content
                            }
                        })
                    ))
                end)
            }
        })
    )
end
