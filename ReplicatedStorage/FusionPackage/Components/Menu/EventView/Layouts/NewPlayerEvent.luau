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

type Properties = {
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

    scope:Observer(eventStates.EventId):onChange(function()
        intro:setPosition(0)
    end)

    return scope:StyledBlock({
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
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                Padding = UDim.new(0, 12),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingRight = scope:Lerp(UDim.new(0, 160), UDim.new(), intro)
                    },
                    props.Content
                }
            }),
            Footer = scope:Computed(function(use, scope: typeof(scope))
                if use(eventStates.HasFooter) then
                    return scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        LayoutOrder = 100,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingRight = scope:Lerp(UDim.new(0, 240), UDim.new(), intro)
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
            Model = scope:Computed(function(use, scope: typeof(scope))
                if use(eventStates.HasModel) then
                    return scope:ViewportModel({
                        Size = UDim2.fromOffset(640, 640),
                        Position = UDim2.fromScale(0.2, 0.6),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Model = eventStates.Model,
                        Offset = scope:Computed(function(use, scope: typeof(scope))
                            local intro = use(intro)
                            local yPos = (1 - intro) * -1
                            local introRotation = (1 - intro) * 1
                            local rotation = CFrame.fromOrientation(0, 0.5 + introRotation, 0)
                            return CFrame.new(0, yPos, 0) * rotation
                        end),
                        OutlineColor = primaryColor,
                        OutlineTransparency = 0,
                        FillColor = primaryColor,
                        FillTransparency = scope:Lerp(0, 1, intro),
                        Distance = scope:Lerp(5.5, 4.5, intro)
                    })
                end
            end),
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
        Overlay = scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Colors.Black,
            BackgroundTransparency = intro
        },
        [Children] = {
            scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill,
                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
            }
        }
    })
end
