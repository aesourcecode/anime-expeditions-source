local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    UnitTextProcessor = require(Package.Components.Base.SplitTextLabel.Processors.Units),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    Sizeless = require(Package.Components.Base.Sizeless),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    SparkleDecal = require(Package.Components.Decals.Sparkle),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    Noise = require(Package.Components.Patterns.Noise),
    ProgressDisplay = require(Package.Components.Menu.EventView.ProgressDisplay),
    RemainingDisplay = require(Package.Components.Menu.EventView.RemainingDisplay),
    EventTimer = require(Package.Components.Menu.EventView.EventTimer),
    EventDescription = require(Package.Components.Menu.EventView.Shared.EventDescription),
    EventActions = require(Package.Components.Menu.EventView.Shared.EventActions)
}

export type Properties = {
    EventStates: EventProcessor.State,
    Content: Fusion.Child?,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local eventStates = props.EventStates

    -- Styling
    local intro = scope:Intro(6)
    local primaryColor = scope:KeyOf(eventStates.Gradient, "Keypoints", 2, "Value")
    local splitName = scope:Output(string.split, eventStates.DisplayName, " ")

    scope:Observer(eventStates.EventId):onChange(function()
        intro:setPosition(0)
    end)

    return scope:StyledBlock(Utils.merge(props, {
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        Padding = UDim.new(0, 24),
        LayoutOrder = 10,

        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 48),
                PaddingBottom = UDim.new(0, 48),
                PaddingLeft = UDim.new(0, 48),
                PaddingRight = scope:InsetPadding("Right", UDim.new(0, 48), true)
            },
            Header = scope:Block({
                Size = UDim2.fromOffset(800, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = scope:Lerp(UDim.new(0, 80), UDim.new(), intro)
                    },
                    Timer = scope:EventTimer({
                        EventStates = eventStates
                    }),
                    TimerPadding = scope:New "Frame" {
                        Size = UDim2.fromOffset(0, 8),
                        LayoutOrder = 5
                    },
                    scope:Block({
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, -24),
                        LayoutOrder = 10,

                        [Children] = {
                            scope:ShadowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:KeyOf(splitName, 1),
                                TextSize = 80,
                                TextGradient = eventStates.Gradient,
                                GradientRotation = 90,
                                StrokeThickness = 5,
                                ShadowOffset = Vector2.new(0, 4),
                                LayoutOrder = 10,

                                [Children] = scope:Sizeless({
                                    [Children] = {
                                        scope:SparkleDecal({
                                            Position = UDim2.fromScale(0, 0.5),
                                            AnchorPoint = Vector2.new(1, 0.5),

                                            [Children] = scope:New "UIGradient" {
                                                Color = scope:Output(Utils.overlay, eventStates.Gradient),
                                                Rotation = 90
                                            }
                                        }),
                                        scope:SparkleDecal({
                                            Position = UDim2.fromScale(1, 0.5),
                                            AnchorPoint = Vector2.new(0, 0.5),
                                            MirrorXAxis = true,

                                            [Children] = scope:New "UIGradient" {
                                                Color = scope:Output(Utils.overlay, eventStates.Gradient),
                                                Rotation = 90
                                            }
                                        })
                                    }
                                })
                            }),
                            scope:ShadowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:KeyOf(splitName, 2),
                                TextSize = 96,
                                TextGradient = eventStates.Gradient,
                                GradientRotation = 90,
                                StrokeThickness = 5,
                                ShadowOffset = Vector2.new(0, 4),
                                LayoutOrder = 10
                            })
                        }
                    }),
                    Description = scope:Computed(function(use, scope: typeof(scope))
                        if use(eventStates.HasDescriptions) then
                            return scope:EventDescription({
                                EventStates = eventStates,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                TextXAlignment = Enum.TextXAlignment.Center,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                LayoutOrder = 30
                            })
                        end
                    end)
                }
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                Padding = UDim.new(0, 12),
                LayoutOrder = 50,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UISizeConstraint" {
                        MaxSize = Vector2.new(1080, math.huge)
                    },
                    scope:New "UIPadding" {
                        PaddingTop = scope:Lerp(UDim.new(0, 160), UDim.new(), intro)
                    },
                    props.Content
                }
            }),
            Footer = scope:Computed(function(use, scope: typeof(scope))
                if use(eventStates.HasFooter) then
                    return scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        LayoutOrder = 100,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingBottom = scope:Lerp(UDim.new(0, 64), UDim.new(), intro)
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
                Size = UDim2.fromOffset(640, 640),
                Position = UDim2.fromScale(0.5, 0.6),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Model = eventStates.Model,
                Offset = scope:Computed(function(use, scope: typeof(scope))
                    local rotation = use(eventStates.ModelRotation) or 0.5
                    local intro = use(intro)
                    local yPos = (1 - intro) * -1
                    local introRotation = (1 - intro) * 1.5
                    return CFrame.new(0, yPos, 0) * CFrame.fromOrientation(0, rotation + introRotation, 0)
                end),
                OutlineColor = scope:KeyOf(eventStates.Gradient, "Keypoints", 2, "Value"),
                OutlineTransparency = 0.5,
                FillColor = scope:Lerp(primaryColor, Colors.Black, intro),
                FillTransparency = scope:Lerp(0, 0.75, intro),
                Distance = scope:Lerp(7.5, 4.5, intro)
            }),
            scope:DirectionalSpecks({
                Gradient = scope:Output(Utils.overlay, eventStates.ActiveGradient),
                Direction = -Vector2.yAxis,
                Transparency = scope:Spring(
                    scope:Switch(eventStates.IsActive)({
                        [false] = 1,
                        [true] = 0
                    }),
                    25
                ),
                Count = 24,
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
