local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ProgressDisplay = require(Package.Components.Menu.EventView.ProgressDisplay),
    RemainingDisplay = require(Package.Components.Menu.EventView.RemainingDisplay),
    EventTimer = require(Package.Components.Menu.EventView.EventTimer),
    StyledEventDescription = require(Package.Components.Menu.EventView.Shared.StyledEventDescription),
    EventActions = require(Package.Components.Menu.EventView.Shared.EventActions)
}

export type Properties = StyledBlock.Properties & {
    EventStates: EventProcessor.State,
    Content: Fusion.Child?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local eventStates = props.EventStates

    -- Styling
    local intro = scope:Intro(6)

    scope:Observer(eventStates.EventId):onChange(function()
        intro:setPosition(0)
    end)

    return scope:StyledBlock(Utils.merge(props, {
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        Padding = UDim.new(0, 24),
        LayoutOrder = 10,

        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 64),
                PaddingBottom = UDim.new(0, 48),
                PaddingLeft = UDim.new(0, 48),
                PaddingRight = scope:InsetPadding("Right", UDim.new(0, 48), true)
            },
            Header = scope:Block({
                Size = UDim2.fromOffset(800, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                Padding = UDim.new(0, -2),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingRight = scope:Lerp(UDim.new(0, 80), UDim.new(), intro)
                    },
                    scope:FlowLabel({
                        Text = eventStates.Label,
                        TextSize = 28,
                        TextGradient = eventStates.ActiveGradient,
                        TextXAlignment = Enum.TextXAlignment.Right,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                    }),
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = eventStates.DisplayName,
                        TextSize = 56,
                        TextXAlignment = Enum.TextXAlignment.Right,
                        LayoutOrder = 10
                    }),
                    TimerPadding = scope:New "Frame" {
                        Size = UDim2.fromOffset(0, 12),
                        LayoutOrder = 15
                    },
                    Timer = scope:EventTimer({
                        EventStates = eventStates,
                        LayoutOrder = 20
                    }),
                    DescriptionPadding = scope:New "Frame" {
                        Size = UDim2.fromOffset(0, 16),
                        LayoutOrder = 25
                    },
                    Description = scope:Computed(function(use, scope: typeof(scope))
                        if use(eventStates.HasDescriptions) then
                            return scope:StyledEventDescription({
                                EventStates = eventStates,
                                LayoutOrder = 30
                            })
                        end
                    end)
                }
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                Padding = UDim.new(0, 12),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UISizeConstraint" {
                        MaxSize = Vector2.new(1080, math.huge)
                    },
                    scope:New "UIPadding" {
                        PaddingRight = scope:Lerp(UDim.new(0, 160), UDim.new(), intro)
                    },
                    scope:StyledScrollingFrame({
                        Size = UDim2.fromScale(1, 1),
                        ScrollBarInset = UDim.new(0, 12),
                        ScrollBarImageColor3 = scope:KeyOf(eventStates.Gradient, "Keypoints", 1, "Value"),
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        VerticalAlignment = Enum.VerticalAlignment.Bottom,
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 8),
                        PaddingLeft = UDim.new(0, 8),
                        PaddingRight = UDim.new(0, 8),
                        Padding = UDim.new(0, 12),

                        Content = {
                            props.Content
                        },
                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                }
            }),
            SubFooter = scope:Computed(function(use, scope: typeof(scope))
                if use(eventStates.HasSubFooter) then
                    return scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        Padding = UDim.new(0, 12),
                        LayoutOrder = 90,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingRight = scope:Lerp(UDim.new(0, 240), UDim.new(), intro)
                            },
                            ProgressDisplay = scope:Computed(function(use, scope: typeof(scope))
                                if use(eventStates.ProgressDisplay) == "Progress" then
                                    return scope:ProgressDisplay(Utils.merge(props, {
                                        Size = UDim2.fromOffset(640, 20)
                                    }))
                                end
                            end),
                            RemainingDisplay = scope:Computed(function(use, scope: typeof(scope))
                                if use(eventStates.ProgressDisplay) == "Remaining" then
                                    return scope:RemainingDisplay(Utils.merge(props, {
                                        Size = UDim2.fromOffset(640, 0)
                                    }))
                                end
                            end)
                        }
                    })
                end
            end),
            Footer = scope:Computed(function(use, scope: typeof(scope))
                if use(eventStates.HasFooter) then
                    return scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        LayoutOrder = 100,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingRight = scope:Lerp(UDim.new(0, 320), UDim.new(), intro)
                            },
                            scope:EventActions({
                                EventStates = eventStates
                            })
                        }
                    })
                end
            end)
        },
        Styling = {
            props.Styling,

            FeaturedUnit = scope:ViewportModel({
                Size = UDim2.fromOffset(320, 320),
                Position = UDim2.fromScale(0.2, 0.6),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Model = eventStates.Model,
                Offset = scope:Computed(function(use, scope: typeof(scope))
                    local rotation = use(eventStates.ModelRotation) or 0.5
                    return CFrame.fromOrientation(0, rotation, 0)
                end),
                OutlineColor = Colors.Black,
                OutlineTransparency = 0.5,
                FillColor = Colors.Black,
                FillTransparency = scope:Spring(
                    scope:Switch(eventStates.IsActive)({
                        [false] = 0.1,
                        [true] = 1
                    }),
                    25
                ),
                Distance = 5
            }),
            scope:Shine({
                Size = UDim2.fromScale(2.5, 2.5),
                Position = UDim2.fromScale(1, 0),
                AnchorPoint = Vector2.new(0.4, 0.6),
                Transparency = scope:Spring(
                    scope:Switch(eventStates.IsActive)({
                        [false] = 1,
                        [true] = 0.5
                    }),
                    25
                ),
                Gradient = scope:Output(Utils.overlay, eventStates.ActiveGradient),

                [Children] = scope:New "UIAspectRatioConstraint" {}
            }),
            scope:DirectionalSpecks({
                Gradient = scope:Output(Utils.overlay, eventStates.ActiveGradient),
                Direction = Vector2.yAxis,
                Transparency = scope:Spring(
                    scope:Switch(eventStates.IsActive)({
                        [false] = 1,
                        [true] = 0
                    }),
                    25
                ),
                Count = 32,
                ClipsDescendants = true
            })
        },
        Overlay = {
            props.Overlay,

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = intro
            }
        },
        [Children] = {
            props[Children],

            scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill,
                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
            }
        }
    }))
end
