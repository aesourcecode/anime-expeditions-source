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
    ViewportGui = require(Package.Components.Base.ViewportGui),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Shine = require(Package.Components.Effects.Shine),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ProgressDisplay = require(Package.Components.Menu.EventView.ProgressDisplay),
    RemainingDisplay = require(Package.Components.Menu.EventView.RemainingDisplay),
    EventTimer = require(Package.Components.Menu.EventView.EventTimer),
    StyledEventDescription = require(Package.Components.Menu.EventView.Shared.StyledEventDescription),
    EventActions = require(Package.Components.Menu.EventView.Shared.EventActions),
    OverheadGui = require(Package.Components.HUD.PlayerOverhead.OverheadGui),
    Billboards = require(Package.Components.Base.Billboards),
    ScreenGui = require(Package.Components.Base.ScreenGui)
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

    -- States
    local creatorName = scope:Fallback(scope:KeyOf(eventStates.Info, "CreatorName"), eventStates.Player.DisplayName)

    -- Styling
    local intro = scope:Intro(6)
    local primaryColor = scope:KeyOf(eventStates.Gradient, "Keypoints", 1, "Value")

    scope:Observer(eventStates.EventId):onChange(function()
        intro:setPosition(0)
    end)

    -- Background Image
    scope:ViewportGui({
        LightInfluence = 0,
        Distance = 19,
        ZOffset = -10,

        [Children] = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 0.9,
                ZIndex = 10,

                [Children] = {
                    scope:GradientShine({
                        Color = eventStates.Gradient,
                        Speed = 0.25,
                        Interval = 0.5,
                        Rotation = -90
                    })
                }
            }
        }
    })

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
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                Padding = UDim.new(0, -2),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingRight = scope:Lerp(UDim.new(0, 80), UDim.new(), intro)
                    },
                    scope:FlowLabel({
                        Text = eventStates.DisplayName,
                        TextSize = 36,
                        TextGradient = eventStates.ActiveGradient,
                        TextXAlignment = Enum.TextXAlignment.Right,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        FontFace = Font.fromId(12187371840, Enum.FontWeight.ExtraBold),
                        LineJoinMode = Enum.LineJoinMode.Miter
                    }),
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = creatorName,
                        TextSize = 64,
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
                Size = UDim2.fromScale(0.6, 0),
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
                    props.Content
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
                                        Size = UDim2.fromOffset(640, 20),
                                        LayoutOrder = 100
                                    }))
                                end
                            end),
                            RemainingDisplay = scope:Computed(function(use, scope: typeof(scope))
                                if use(eventStates.ProgressDisplay) == "Remaining" then
                                    return scope:RemainingDisplay(Utils.merge(props, {
                                        Size = UDim2.new(),
                                        AutomaticSize = Enum.AutomaticSize.XY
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
            Featured = scope:ViewportModel({
                Size = UDim2.fromOffset(320, 320),
                Position = scope:Lerp(UDim2.new(0.2, 0, 0.6, 160), UDim2.fromScale(0.2, 0.6), intro),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Model = eventStates.Model,
                Offset = scope:Computed(function(use, scope: typeof(scope))
                    local rotation = use(eventStates.ModelRotation) or 0.5
                    return CFrame.fromOrientation(0, rotation, 0)
                end),
                LightColor = primaryColor,
                OutlineColor = primaryColor,
                OutlineTransparency = 0.25,
                FillColor = primaryColor,
                FillTransparency = scope:Lerp(0, 1, intro),
                Scale = 1.2,
                Distance = 6,

                OnModelCreated = function(scope: Fusion.Scope, model: Model)
                    local head = model:FindFirstChild("Head")
                    if head then
                        local scope = innerScope(scope, Fusion, State, Components)
                        local billboards = scope:Billboards()
                        local isVisible = scope:Value(false)
                        local isShown = scope:IsValid(scope:PropertyOf(model, "Parent"))
                        local uiScale = scope:New "UIScale" {
                            Scale = scope:DeviceScale()
                        }

                        -- Same overhead as live players, pinned over the featured model's
                        -- head
                        local overheadGui = scope:Computed(function(use, scope: typeof(scope))
                            if use(isVisible) and use(isShown) then
                                return scope:OverheadGui({
                                    AnchorPoint = Vector2.new(0.5, 1),
                                    DisplayName = creatorName,
                                    Label = `[Featured Creator]`,
                                    LabelGradient = eventStates.Gradient,
                                    UIScale = uiScale
                                })
                            end
                        end)
                        billboards[head] = {
                            Gui = overheadGui,
                            Visible = isVisible,
                            Offset = Vector3.new(0, 1.3, 0),
                            MaxVisibleDistance = math.huge,
                            DisableScaling = true
                        }
                        table.insert(scope, function()
                            billboards[head] = nil
                        end)

                        scope:ScreenGui({
                            Name = "FeaturedCreatorOverhead",
                            ClipToDeviceSafeArea = false,
                            ScreenInsets = Enum.ScreenInsets.None,
                            DisplayOrder = 11,

                            [Children] = overheadGui
                        })
                    end
                end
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
            BottomShine = scope:New "Frame" {
                Size = UDim2.new(1.5, 0, 0.25, 0),
                Position = UDim2.fromScale(1, 1),
                AnchorPoint = scope:Lerp(Vector2.new(1, 0.5), Vector2.new(1, 1), intro),
                BackgroundTransparency = scope:Lerp(1, 0.5, intro),
                ZIndex = 25,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    scope:New "UIGradient" {
                        Color = eventStates.ActiveGradient,
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 1),
                            NumberSequenceKeypoint.new(0.5, 1),
                            NumberSequenceKeypoint.new(0.501, 0),
                            NumberSequenceKeypoint.new(1, 1)
                        }),
                        Rotation = 98
                    }
                }
            },
            TopShine = scope:New "Frame" {
                Size = UDim2.new(1.5, 0, 0.25, 0),
                Position = UDim2.fromScale(0, 0),
                AnchorPoint = scope:Lerp(Vector2.new(0, 0.5), Vector2.new(0, 0), intro),
                BackgroundTransparency = scope:Lerp(1, 0.5, intro),
                ZIndex = 25,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    scope:New "UIGradient" {
                        Color = eventStates.ActiveGradient,
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 1),
                            NumberSequenceKeypoint.new(0.5, 0),
                            NumberSequenceKeypoint.new(0.501, 1),
                            NumberSequenceKeypoint.new(1, 1)
                        }),
                        Rotation = 98
                    }
                }
            }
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
