local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BorderGlow = require(Package.Components.Decals.BorderGlow),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    NotificationIcon = require(Package.Components.Icons.Notification),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ButtonBase = require(Package.Components.Base.Button),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    WheelDesign = require(Package.Components.Decals.WheelDesign),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    DirectionalBurst = require(Package.Components.Effects.DirectionalBurst),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    EventProcessor = require(Package.Components.Processors.Event),
    HighlightInput = require(Package.Components.Effects.HighlightInput)
}

type Properties = ButtonBase.Properties & {
    EventId: Fusion.UsedAs<string>?,
    EventStates: EventProcessor.State?,
    TextSize: Fusion.UsedAs<number>?,
    LabelTextSize: Fusion.UsedAs<number>?,
    TimerTextSize: Fusion.UsedAs<number>?,
    ContentInset: Fusion.UsedAs<number>?,
    TimerGap: Fusion.UsedAs<number>?,
    DecalTransparency: Fusion.UsedAs<number>?,
    FillTransparency: Fusion.UsedAs<number>?
}
local DefaultProperties = {
    Size = UDim2.new(1, 0, 0, 108),
    AnchorPoint = Vector2.zero,
    DisableScaling = true,
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local eventStates: EventProcessor.State = props.EventStates or scope:EventProcessor(props)

    -- Styling
    local button = scope:Value()
    local backgroundEffect = scope:Value()
    local overlayEffect = scope:Value()
    local buttonStates = scope:ButtonStates(button)

    local function shine()
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.25,
            Gradient = eventStates.ActiveGradient,
            Lifetime = 1,
            Rotation = 0,
            ZIndex = 4,
            CornerRadius = props.CornerRadius,
            Parent = backgroundEffect
        })
        scope:DirectionalBurst({
            Size = UDim2.fromScale(1.5, 1),
            Gradient = eventStates.ActiveGradient,
            Count = 6,
            Lifetime = 2,
            Direction = Vector2.xAxis,
            Parent = overlayEffect
        })
    end

    scope:Observer(props.Selected):onBind(function()
        if peek(props.Selected) then
            shine()
        end
    end)

    return button:set(scope:ButtonBase(Utils.merge(props, {
        Content = {

            --[[
                Beginner's Path Navigation Highlight

                If player has unclaimed reward and event is unselected,
                button is highlighted.
            ]]
            Navigation = scope:Computed(function(use, scope: typeof(scope))
                if use(eventStates.EventId) ~= "NewPlayerEvent" then
                    return
                end
                if use(props.Selected) or not use(eventStates.HasNotification) then
                    return
                end

                scope:HighlightInput({
                    GuiObjects = { button }
                })
            end),

            scope:StyledBlock({
                Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 12, 1, 12), buttonStates.Spring),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                AutomaticSize = Enum.AutomaticSize.None,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, -2),

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = scope:Computed(function(use)
                            local inset = use(props.ContentInset)
                            return UDim.new(0, inset or (24 + 32 * use(buttonStates.SelectionSpring)))
                        end),
                        PaddingRight = UDim.new(0, 8),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = eventStates.Label,
                        TextSize = props.LabelTextSize or 20,
                        TextGradient = eventStates.ActiveGradient,
                        GradientRotation = 90,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                    }),
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = eventStates.DisplayName,
                        TextSize = props.TextSize or 28,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        LayoutOrder = 10
                    }),
                    scope:New "Frame" {
                        Size = scope:Computed(function(use)
                            return UDim2.fromOffset(0, use(props.TimerGap) or 12)
                        end),
                        LayoutOrder = 15
                    },
                    scope:StyledBlock({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 4),
                        LayoutOrder = 20,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 8),
                                PaddingRight = UDim.new(0, 48),
                                PaddingTop = UDim.new(0, 4),
                                PaddingBottom = UDim.new(0, 4)
                            },
                            scope:Icon_26px({
                                Size = UDim2.fromOffset(20, 20),
                                Icon = Images.Icons_26px.Clock,
                                ImageTransparency = scope:Lerp(0.25, 0, buttonStates.HoverSpring)
                            }),
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = eventStates.TimerText,
                                TextSize = props.TimerTextSize or 18,
                                TextTransparency = scope:Lerp(0.25, 0, buttonStates.HoverSpring),
                                TextXAlignment = Enum.TextXAlignment.Left,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                LayoutOrder = 10
                            })
                        },
                        Styling = {
                            scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundColor3 = Colors.Black,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = UDim.new(0, 6)
                                    },
                                    scope:New "UIGradient" {
                                        Transparency = NumberSequence.new(0, 1)
                                    }
                                }
                            },
                            scope:Stroke({
                                Thickness = 2,
                                Color = Colors.White,
                                Transparency = 0.75,
                                CornerRadius = UDim.new(0, 6),

                                [Children] = {
                                    scope:New "UIGradient" {
                                        Color = eventStates.ActiveGradient,
                                        Transparency = NumberSequence.new(0, 1)
                                    }
                                }
                            })
                        }
                    })
                },
                Styling = {
                    scope:RoundFrame({
                        Size = scope:Lerp(UDim2.new(0, 8, 1, 0), UDim2.new(0, 32, 1, 0), buttonStates.SelectionSpring),
                        BackgroundTransparency = scope:Lerp(0.5, 0, buttonStates.SelectionSpring),
                        CornerRadius = props.CornerRadius,
                        CornerPosition = Vector2.new(0, 0.5),

                        DirectChildren = {
                            scope:Icon_26px({
                                Icon = Images.Icons_26px.RightArrow,
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                ImageTransparency = scope:Switch(props.Selected)({
                                    Default = 1,
                                    [true] = 0
                                })
                            })
                        },

                        [Children] = {
                            scope:New "UIGradient" {
                                Color = eventStates.ActiveGradient,
                                Rotation = 90
                            }
                        }
                    }),
                    Fill = backgroundEffect:set(scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.Black,
                        ZIndex = -25,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            }
                        }
                    }),
                    MapPreview = scope:New "ImageLabel" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        Image = scope:Fallback(eventStates.BackgroundImage, ""),
                        ImageTransparency = scope:Lerp(
                            scope:Switch(props.Selected)({
                                Default = 0.8,
                                [true] = 0.5
                            }),
                            0.25,
                            buttonStates.HoverSpring
                        ),
                        ScaleType = Enum.ScaleType.Crop,
                        ZIndex = -24,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Transparency = NumberSequence.new(1, 0)
                            }
                        }
                    },
                    Decal = scope:WheelDesign({
                        Size = UDim2.fromScale(1, 1),
                        ImageColor3 = Colors.Black,
                        ImageTransparency = props.DecalTransparency or 0.5,
                        ZIndex = -23,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            }
                        }
                    }),
                    Gradient = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = scope:Fallback(
                            props.FillTransparency,
                            scope:Lerp(0.75, 0.5, buttonStates.HoverSpring)
                        ),
                        ZIndex = -20,

                        [Children] = {
                            scope:New "UIGradient" {
                                Color = eventStates.ActiveGradient,
                                Transparency = NumberSequence.new(1, 0),
                                Offset = scope:Lerp(Vector2.zero, Vector2.new(-0.25, 0), buttonStates.HoverSpring)
                            },
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            }
                        }
                    },
                    scope:Stroke({
                        Thickness = 2,
                        Inset = 2,
                        Color = Colors.Black,
                        CornerRadius = props.CornerRadius,
                        ZIndex = 10
                    }),
                    scope:HoverStroke({
                        Inset = 0,
                        Hovering = buttonStates.Hovering,
                        CornerRadius = props.CornerRadius,
                        ZIndex = 10
                    }),
                    Selected = scope:Computed(function(use, scope: typeof(scope))
                        if use(props.Selected) then
                            return scope:Stroke({
                                Color = Colors.White,
                                Thickness = 2,
                                Transparency = 0.25,
                                CornerRadius = props.CornerRadius,
                                ZIndex = -10,

                                [Children] = {
                                    scope:New "UIGradient" {
                                        Color = scope:ScrollingGradient({
                                            ColorSequence = eventStates.ActiveGradient
                                        })
                                    }
                                }
                            })
                        end
                    end),
                    LeftShine = scope:New "Frame" {
                        Size = UDim2.new(0.5, 0, 0, 80),
                        Position = UDim2.fromScale(0, 1),
                        AnchorPoint = Vector2.new(0, 1),
                        BackgroundTransparency = scope:Lerp(0.5, 0.25, buttonStates.HoverSpring),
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
                                    NumberSequenceKeypoint.new(0.501, 0.8),
                                    NumberSequenceKeypoint.new(1, 1)
                                }),
                                Rotation = 98
                            }
                        }
                    },
                    RightShine = scope:New "Frame" {
                        Size = UDim2.new(0.5, 0, 0, 80),
                        Position = UDim2.fromScale(1, 1),
                        AnchorPoint = Vector2.new(1, 1),
                        BackgroundTransparency = scope:Lerp(0.5, 0.25, buttonStates.HoverSpring),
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
                                    NumberSequenceKeypoint.new(0.501, 0.8),
                                    NumberSequenceKeypoint.new(1, 1)
                                }),
                                Rotation = 82
                            }
                        }
                    }
                },
                Overlay = {
                    overlayEffect:set(scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1
                    }),
                    Notification = scope:Computed(function(use, scope: typeof(scope))
                        if use(eventStates.HasNotification) then
                            return scope:NotificationIcon({})
                        end
                    end)
                }
            })
        }
    })))
end
