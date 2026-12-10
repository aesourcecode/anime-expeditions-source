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
    Sizeless = require(Package.Components.Base.Sizeless),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    SparkleDecal = require(Package.Components.Decals.Sparkle),
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ProgressDisplay = require(Package.Components.Menu.EventView.ProgressDisplay),
    RemainingDisplay = require(Package.Components.Menu.EventView.RemainingDisplay),
    EventTimer = require(Package.Components.Menu.EventView.EventTimer),
    EventDescription = require(Package.Components.Menu.EventView.Shared.EventDescription),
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
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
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
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 4),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = scope:Lerp(UDim.new(0, 80), UDim.new(), intro)
                    },
                    Timer = scope:EventTimer({
                        EventStates = eventStates
                    }),
                    scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = eventStates.DisplayName,
                        TextSize = 64,
                        TextGradient = eventStates.ActiveGradient,
                        GradientRotation = 90,
                        TextXAlignment = Enum.TextXAlignment.Center,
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
                    scope:EventDescription({
                        Size = UDim2.fromOffset(640, 0),
                        EventStates = eventStates,
                        TextXAlignment = Enum.TextXAlignment.Center,
                        LayoutOrder = 15
                    })
                }
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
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
                    props.Content
                }
            }),
            SubFooter = scope:Computed(function(use, scope: typeof(scope))
                if use(eventStates.HasSubFooter) then
                    return scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, 12),
                        LayoutOrder = 5,
                        ZIndex = 10,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingTop = scope:Lerp(UDim.new(0, 32), UDim.new(), intro)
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
            Actions = scope:Computed(function(use, scope: typeof(scope))
                if use(eventStates.HasFooter) then
                    return scope:EventActions({
                        EventStates = eventStates,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        LayoutOrder = 100
                    })
                end
            end)
        },
        Styling = {
            Model = scope:Computed(function(use, scope: typeof(scope))
                if use(eventStates.HasModel) then
                    return scope:ViewportModel({
                        Size = UDim2.fromOffset(640, 640),
                        Position = UDim2.fromScale(0.15, 0.55),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Model = eventStates.Model,
                        Offset = scope:Computed(function(use, scope: typeof(scope))
                            local intro = use(intro)
                            local yPos = 0.25 + (1 - intro) * -1
                            local introRotation = (1 - intro) * 1
                            local rotation = CFrame.fromOrientation(0, 0.25 + introRotation, 0)
                            return CFrame.new(0, yPos, 0) * rotation
                        end),
                        OutlineColor = primaryColor,
                        OutlineTransparency = 0,
                        FillColor = primaryColor,
                        FillTransparency = scope:Lerp(0, 1, intro),
                        Distance = scope:Lerp(4.5, 5, intro)
                    })
                end
            end),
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
