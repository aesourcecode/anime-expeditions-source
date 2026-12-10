local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local ThemedBlock = require(Package.Components.Base.StyledBlock.Themed)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Frame = require(Package.Components.Base.Frame),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    NotificationIcon = require(Package.Components.Icons.Notification),
    SparkleDecal = require(Package.Components.Decals.Sparkle),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    QuestCategoryProcessor = require(Package.Components.Processors.QuestCategory),
    Flow = require(Package.Components.Effects.Flow),
    Shine = require(Package.Components.Effects.Shine),
    EventTimer = require(Package.Components.Menu.EventView.EventTimer),
    EventActions = require(Package.Components.Menu.EventView.Shared.EventActions),
    StyledEventDescription = require(Package.Components.Menu.EventView.Shared.StyledEventDescription)
}

type Properties = ThemedBlock.Properties & {
    EventStates: EventProcessor.State,
    MenuStates: {
        TargetPage: Fusion.Value<string>
    },
    Gradient: Fusion.UsedAs<ColorSequence>?
}
local DefaultProperties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    Padding = UDim.new(0, 24)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local menuStates = props.MenuStates
    local eventStates = props.EventStates

    -- Styling
    local intro = scope:Intro(6)
    local gradient = props.Gradient
    local _primaryColor = scope:KeyOf(gradient, "Keypoints", 2, "Value")
    local _secondaryColor = scope:KeyOf(gradient, "Keypoints", 1, "Value")

    return scope:ThemedBlock(Utils.merge(props, {
        Content = {
            scope:New "UIPadding" {
                PaddingTop = scope:Lerp(UDim.new(0, -64), UDim.new(0, 64), intro),
                PaddingBottom = UDim.new(0, 24),
                PaddingLeft = UDim.new(0, 48),
                PaddingRight = scope:InsetPadding("Right", UDim.new(0, 48), true)
            },
            Header = scope:ThemedBlock({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, -2),

                Content = {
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
                            scope:FlowLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = eventStates.DisplayName,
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
                                Size = UDim2.fromOffset(800, 0),
                                EventStates = eventStates,
                                BackgroundTransparency = 0.25,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                LayoutOrder = 30
                            })
                        end
                    end)
                },
                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                }
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                Padding = UDim.new(0, 24),
                LayoutOrder = 10,
                ZIndex = 10,

                [Children] = {}
            }),
            Footer = scope:Block({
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
                        EventStates = eventStates,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        HorizontalFlex = Enum.UIFlexAlignment.Fill,
                        ButtonTheme = "Fishing",
                        ButtonSize = UDim2.fromOffset(0, 64),
                        ButtonProps = {
                            Stages = {
                                Text = "Event Gamemode",
                                Size = UDim2.fromOffset(40, 72),
                                Gradient = eventStates.Gradient,
                                Disabled = false,
                                LayoutOrder = 50,

                                [OnEvent("Activated")] = function()
                                    menuStates.TargetPage:set("Gamemode")
                                end
                            },
                            Quests = {
                                Text = "Quests",
                                LayoutOrder = 40
                            },
                            Shop = {
                                Text = "Shop",
                                Gradient = Colors.Gradients.Blue,
                                LayoutOrder = 60
                            }
                        },

                        [Children] = scope:New "UISizeConstraint" {
                            MaxSize = Vector2.new(1120, math.huge)
                        }
                    })
                }
            })
        },
        Styling = {
            scope:New "Frame" {
                Size = UDim2.new(1, 16, 1, 16),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,

                [Keys.Parallax] = true,

                [Children] = {
                    Models = scope:Computed(function(use, scope: typeof(scope))
                        local units = {}
                        for _, unitName in
                            {
                                "YamamotoEVO",
                                "HarribelEVO",
                                "SinbadEVO",
                                "WeatherEVO",
                                "WaterMagicianEVO"
                            }
                        do
                            table.insert(
                                units,
                                scope:UnitProcessor({
                                    Asset = unitName,
                                    Data = scope:Switch(unitName)({
                                        Default = {},
                                        SinbadEVO = { Shiny = true }
                                    })
                                })
                            )
                        end

                        return scope:Block({
                            Size = UDim2.fromOffset(1280, 640),
                            AutomaticSize = Enum.AutomaticSize.None,
                            Position = UDim2.fromScale(0.5, 0.65),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            Padding = UDim.new(0, 32),

                            [Children] = {
                                scope:ForPairs(units, function(use, scope: typeof(scope), index: number, unitStates)
                                    local distance = 5.5
                                        + (math.abs(math.cos(math.pi * (index - 1) / (#units - 1)))) * 1.5
                                    local _color1 = scope:KeyOf(eventStates.Gradient, "Keypoints", 1, "Value")
                                    local color2 = scope:KeyOf(eventStates.Gradient, "Keypoints", 2, "Value")

                                    return index,
                                        scope:ViewportModel({
                                            Size = UDim2.fromOffset(640, 640),
                                            Model = unitStates.Model,
                                            Offset = scope:Computed(function(use, scope: typeof(scope))
                                                local intro = use(intro)
                                                local yPos = (1 - intro) * -1
                                                return CFrame.new(0, yPos, 0)
                                            end),
                                            Scale = 0.8,
                                            Distance = scope:Lerp(distance + 0.5, distance, intro),
                                            LightColor = color2,
                                            LightBrightness = 0.25,
                                            FillColor = Colors.Black,
                                            FillTransparency = 0.85,
                                            OutlineColor = color2,
                                            OutlineTransparency = 0.5,
                                            UseDeviceScale = true,
                                            LayoutOrder = index,

                                            [Children] = scope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            }
                                        })
                                end)
                            }
                        })
                    end)
                }
            }
        }
    }))
end
