local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Sizeless = require(Package.Components.Base.Sizeless),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    NotificationIcon = require(Package.Components.Icons.Notification),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    SparkleDecal = require(Package.Components.Decals.Sparkle),
    CrowDecal = require(Package.Components.Decals.CrowDecal),
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    Chain = require(Package.Components.Effects.ScrollingBase.Chain),
    ShineSwipeGradient = require(Package.Components.Effects.ShineSwipeGradient),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ProgressDisplay = require(Package.Components.Menu.EventView.ProgressDisplay),
    RemainingDisplay = require(Package.Components.Menu.EventView.RemainingDisplay),
    EventTimer = require(Package.Components.Menu.EventView.EventTimer),
    StyledEventDescription = require(Package.Components.Menu.EventView.Shared.StyledEventDescription),
    EventActions = require(Package.Components.Menu.EventView.Shared.EventActions),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    QuestCategoryProcessor = require(Package.Components.Processors.QuestCategory),
    HasBattlepassNotification = require(Package.Components.Base.Button.MenuButton.Notifications.Battlepass)
}

type Properties = {
    EventStates: EventProcessor.State,
    Intro: Fusion.UsedAs<number>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local eventStates = props.EventStates
    local hasBattlepassNotification = scope:HasBattlepassNotification({
        DataKey = eventStates.EventId
    })

    -- Styling
    local intro = scope:Intro(6)

    return {
        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 64),
                PaddingBottom = UDim.new(0, 48),
                PaddingLeft = UDim.new(0, 48),
                PaddingRight = UDim.new(0, 48)
            },
            Header = scope:Block({
                Size = UDim2.fromOffset(800, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, -2),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = scope:Lerp(UDim.new(0, 80), UDim.new(), intro)
                    },
                    scope:FlowLabel({
                        Text = eventStates.Label,
                        TextSize = 28,
                        TextGradient = scope:Output(Utils.overlay, eventStates.ActiveGradient),
                        StrokeThickness = 4,
                        GradientRotation = 90,
                        TextXAlignment = Enum.TextXAlignment.Center,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        LayoutOrder = 20
                    }),
                    scope:StyledBlock({
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, -24),
                        LayoutOrder = 10,
                        ZIndex = -10,

                        Content = {
                            scope:ShadowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = "Villain",
                                TextSize = 92,
                                TextGradient = eventStates.Gradient,
                                GradientRotation = 90,
                                StrokeThickness = 5,
                                ShadowOffset = Vector2.new(0, 4),
                                FontFace = Font.fromId(12187372175),
                                LayoutOrder = 10,

                                [Children] = scope:Sizeless({
                                    [Children] = {
                                        scope:SparkleDecal({
                                            Position = UDim2.fromScale(0, 0.5),
                                            AnchorPoint = Vector2.new(1, 0.5),
                                            MirrorYAxis = true,

                                            [Children] = scope:New "UIGradient" {
                                                Color = scope:Output(Utils.overlay, eventStates.Gradient),
                                                Rotation = 90
                                            }
                                        }),
                                        scope:SparkleDecal({
                                            Position = UDim2.fromScale(1, 0.5),
                                            AnchorPoint = Vector2.new(0, 0.5),
                                            MirrorXAxis = true,
                                            MirrorYAxis = true,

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
                                Text = "Invasion",
                                TextSize = 100,
                                TextGradient = eventStates.Gradient,
                                GradientRotation = 90,
                                StrokeThickness = 5,
                                ShadowOffset = Vector2.new(0, 4),
                                FontFace = Font.fromId(12187372175),
                                LayoutOrder = 10
                            })
                        },
                        Styling = {
                            scope:CrowDecal({
                                Size = scope:Lerp(UDim2.fromOffset(800, 800), UDim2.fromOffset(400, 400), intro),
                                Position = UDim2.fromScale(0, 0.45),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                ImageColor3 = Colors.DarkGray,
                                ImageGradient = eventStates.Gradient,
                                GradientRotation = 45,

                                [Children] = scope:CrowDecal({
                                    Size = UDim2.fromScale(1, 1),
                                    ImageTransparency = 0.5,

                                    [Children] = scope:ShineSwipeGradient({
                                        Gradient = eventStates.Gradient,
                                        Rotation = 45,
                                        Lifetime = 2
                                    })
                                })
                            })
                        }
                    }),
                    TimerPadding = scope:New "Frame" {
                        Size = UDim2.fromOffset(0, 12),
                        LayoutOrder = 5
                    },
                    Timer = scope:EventTimer({
                        EventStates = eventStates
                    }),
                    DescriptionPadding = scope:New "Frame" {
                        Size = UDim2.fromOffset(0, 16),
                        LayoutOrder = 25
                    },
                    Description = scope:Computed(function(use, scope: typeof(scope))
                        if use(eventStates.HasDescriptions) then
                            return scope:StyledEventDescription({
                                EventStates = eventStates,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                LayoutOrder = 30
                            })
                        end
                    end)
                }
            }),
            Content = scope:Block({
                Size = UDim2.fromOffset(1080, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                Padding = UDim.new(0, 12),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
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
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                EventStates = Utils.merge(eventStates, {
                                    HasQuests = scope:IsFilled(eventStates.QuestCategories)
                                }),
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                ButtonSize = UDim2.fromOffset(0, 64),
                                ButtonProps = {
                                    Stages = {
                                        Text = "Event Gamemode",
                                        Size = UDim2.fromOffset(40, 72),
                                        Gradient = eventStates.Gradient,
                                        Disabled = false,
                                        LayoutOrder = 50,

                                        [OnEvent("Activated")] = function()
                                            Actions.SelectPage("Gamemode")
                                        end
                                    },
                                    Quests = {
                                        Text = "Quests",
                                        Gradient = Colors.Gradients.Grey,
                                        LayoutOrder = 40
                                    },
                                    Shop = {
                                        Text = "Shop",
                                        Gradient = Colors.Gradients.Grey,
                                        LayoutOrder = 60
                                    },
                                    Banner = {
                                        Text = "Summon",
                                        Gradient = Colors.Gradients.Grey,
                                        LayoutOrder = 70
                                    }
                                },

                                Content = scope:PrimaryButton({
                                    Size = UDim2.fromOffset(0, 64),
                                    Text = "Battlepass",
                                    TextSize = 24,
                                    Gradient = Colors.Gradients.Grey,
                                    LayoutOrder = 30,

                                    [OnEvent("Activated")] = function()
                                        Actions.SelectPage("Battlepass")
                                    end,

                                    [Children] = {
                                        Claimable = scope:Computed(function(use, scope: typeof(scope))
                                            if use(hasBattlepassNotification) then
                                                return scope:NotificationIcon({})
                                            end
                                        end)
                                    }
                                })
                            })
                        }
                    })
                end
            end)
        },
        Styling = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,

                [Children] = {
                    scope:New "UIScale" {
                        Scale = scope:Lerp(1.25, 1, intro)
                    },
                    Models = scope:Computed(function(use, scope: typeof(scope))
                        local units = {}
                        for _, unitName in { "Grimmjow", "Itachi", "Zeref", "Judar" } do
                            table.insert(
                                units,
                                scope:UnitProcessor({
                                    Asset = unitName
                                })
                            )
                        end

                        return scope:New "Frame" {
                            Size = UDim2.fromOffset(1280, 640),
                            Position = UDim2.fromScale(0.5, 0.65),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundTransparency = 1,

                            [Children] = {
                                scope:ViewportModel({
                                    Size = UDim2.fromOffset(640, 640),
                                    Position = UDim2.fromScale(0.3, 0.6),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Model = units[1].Model,
                                    Offset = scope:Computed(function(use, scope: typeof(scope))
                                        local intro = use(intro)
                                        local yPos = (1 - intro) * -1
                                        return CFrame.new(0, yPos, 0)
                                    end),
                                    Scale = 0.8,
                                    Distance = scope:Lerp(6.5, 5.5, intro),
                                    LightColor = scope:KeyOf(eventStates.Gradient, "Keypoints", 1, "Value"),
                                    LightBrightness = 0.25,
                                    FillColor = Colors.Black,
                                    FillTransparency = 0.75,
                                    OutlineColor = Colors.Black,
                                    OutlineTransparency = 0,
                                    UseDeviceScale = true
                                }),
                                scope:ViewportModel({
                                    Size = UDim2.fromOffset(640, 640),
                                    Position = UDim2.fromScale(0.5, 0.75),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Model = units[2].Model,
                                    Offset = scope:Computed(function(use, scope: typeof(scope))
                                        local intro = use(intro)
                                        local yPos = (1 - intro) * -1
                                        return CFrame.new(0, yPos, 0)
                                    end),
                                    Scale = 0.8,
                                    Distance = scope:Lerp(5.5, 4.5, intro),
                                    LightColor = scope:KeyOf(eventStates.Gradient, "Keypoints", 1, "Value"),
                                    LightBrightness = 0.25,
                                    FillColor = Colors.Black,
                                    FillTransparency = 0.75,
                                    OutlineColor = Colors.Black,
                                    OutlineTransparency = 0,
                                    UseDeviceScale = true
                                }),
                                scope:ViewportModel({
                                    Size = UDim2.fromOffset(640, 640),
                                    Position = UDim2.fromScale(0.7, 0.6),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Model = units[3].Model,
                                    Offset = scope:Computed(function(use, scope: typeof(scope))
                                        local intro = use(intro)
                                        local yPos = (1 - intro) * -1
                                        return CFrame.new(0, yPos, 0)
                                    end),
                                    Scale = 0.8,
                                    Distance = scope:Lerp(6.5, 5.5, intro),
                                    LightColor = scope:KeyOf(eventStates.Gradient, "Keypoints", 1, "Value"),
                                    LightBrightness = 0.25,
                                    FillColor = Colors.Black,
                                    FillTransparency = 0.75,
                                    OutlineColor = Colors.Black,
                                    OutlineTransparency = 0,
                                    UseDeviceScale = true
                                }),
                                scope:ViewportModel({
                                    Size = UDim2.fromOffset(640, 640),
                                    Position = UDim2.fromScale(0.5, 0.4),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Model = units[4].Model,
                                    Offset = scope:Computed(function(use, scope: typeof(scope))
                                        local intro = use(intro)
                                        local yPos = (1 - intro) * -1
                                        return CFrame.new(0, yPos, 0)
                                    end),
                                    Scale = 0.9,
                                    Distance = scope:Lerp(8.5, 7.5, intro),
                                    LightColor = scope:KeyOf(eventStates.Gradient, "Keypoints", 1, "Value"),
                                    LightBrightness = 0.25,
                                    FillColor = Colors.Black,
                                    FillTransparency = 0.75,
                                    OutlineColor = Colors.Black,
                                    OutlineTransparency = 0,
                                    UseDeviceScale = true
                                })
                            }
                        }
                    end)
                }
            }
        }
    }
end
