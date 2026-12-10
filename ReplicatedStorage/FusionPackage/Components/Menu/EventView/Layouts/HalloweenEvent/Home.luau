local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
const OptionalChildren = require("./OptionalChildren")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    NotificationIcon = require(Package.Components.Icons.Notification),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    SparkleDecal = require(Package.Components.Decals.Sparkle),
    EventTimer = require(Package.Components.Menu.EventView.EventTimer),
    StyledEventDescription = require(Package.Components.Menu.EventView.Shared.StyledEventDescription),
    EventActions = require(Package.Components.Menu.EventView.Shared.EventActions),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    HasBattlepassNotification = require(Package.Components.Base.Button.MenuButton.Notifications.Battlepass)
}

type Properties = {
    EventStates: EventProcessor.State,
    Intro: Fusion.UsedAs<number>?,
    [any]: any
}

-- Alucard is the secret unit, in the front-centre slot.
local UNITS = { "Perona", "Alucard", "Brook", "Unohana" }

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local eventStates = props.EventStates
    local battlepassKey = scope:KeyOf(eventStates.Info, "BattlepassKey")
    local hasBattlepass = scope:IsValid(battlepassKey)
    local hasBattlepassNotification = scope:HasBattlepassNotification(nil :: any, {
        DataKey = battlepassKey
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
                        TextGradient = scope:Output(Utils.overlayGradient, eventStates.ActiveGradient),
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
                                Text = eventStates.DisplayName,
                                TextSize = 100,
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
                                                Color = scope:Output(Utils.overlayGradient, eventStates.Gradient),
                                                Rotation = 90
                                            }
                                        }),
                                        scope:SparkleDecal({
                                            Position = UDim2.fromScale(1, 0.5),
                                            AnchorPoint = Vector2.new(0, 0.5),
                                            MirrorXAxis = true,
                                            MirrorYAxis = true,

                                            [Children] = scope:New "UIGradient" {
                                                Color = scope:Output(Utils.overlayGradient, eventStates.Gradient),
                                                Rotation = 90
                                            }
                                        })
                                    }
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
                    Description = scope:Computed(OptionalChildren.description(eventStates))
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
            Footer = scope:Computed(OptionalChildren.homeFooter(eventStates, {
                HasBattlepass = hasBattlepass,
                HasBattlepassNotification = hasBattlepassNotification,
                Intro = intro
            }))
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
                        for _, unitName in UNITS do
                            table.insert(
                                units,
                                scope:UnitProcessor({
                                    Asset = unitName
                                })
                            )
                        end

                        return scope:New "Frame" {
                            Size = UDim2.fromOffset(1600, 800),
                            Position = UDim2.fromScale(0.5, 0.55),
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
                                    Scale = 0.7,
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
                                    Scale = 0.7,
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
                                    Scale = 0.7,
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
                                    Scale = 0.8,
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
