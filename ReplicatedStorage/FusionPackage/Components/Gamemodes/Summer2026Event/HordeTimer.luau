local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local ThemedBlock = require(Package.Components.Base.StyledBlock.Themed)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Block = require(Package.Components.Base.Block),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    UICorner = require(Package.Components.Base.UICorner),
    UIShadow = require(Package.Components.Base.UIShadow),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    DarkTag = require(Package.Components.Labels.DarkTag),
    BaseTooltip = require(Package.Components.Tooltips.Base),
    Hotbar = require(Package.Components.HUD.BottomHUD.Hotbar),
    HighlightInput = require(Package.Components.Effects.HighlightInput),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing)
}

type Properties = ThemedBlock.Properties & {}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(120, 120),
    AutomaticSize = Enum.AutomaticSize.None,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 4)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local mapInfo = Shared.GameMapStates.MapInfo
    local _eventInfo = scope:TKeyOf(Shared.Events, { "Summer2026Event" }, {})
    local stormInterval = scope:TKeyOf(mapInfo, { "HordeInterval" }, 20)
    local stormDuration = scope:TKeyOf(mapInfo, { "StormDurationWaves" }, 5)

    local weather = scope:Computed(function(use)
        local currentWave = use(Shared.GameStates.CurrentWave) or 0
        local stormInterval = use(stormInterval)
        local stormDuration = use(stormDuration)

        if currentWave >= stormInterval and currentWave % stormInterval < stormDuration then
            return "Storm"
        end
        return "Sunny"
    end)
    local wavesLeft = scope:Computed(function(use)
        local currentWave = use(Shared.GameStates.CurrentWave) or 0
        local stormInterval = use(stormInterval)
        local stormDuration = use(stormDuration)
        local intervalWave = currentWave % stormInterval

        if currentWave >= stormInterval and intervalWave < stormDuration then
            return stormDuration - intervalWave
        end
        return stormInterval - intervalWave
    end)
    local rotation = scope:Spring(
        scope:Computed(function(use)
            local currentWave = use(Shared.GameStates.CurrentWave) or 0
            local stormInterval = use(stormInterval)
            local stormDuration = use(stormDuration)
            local output = currentWave / stormInterval * -360

            if currentWave < stormInterval then
                output = -90 + (output * 3 / 4)
            end
            return output
        end),
        12
    )

    -- Styling
    local sunGradient = Colors.Gradients.DaylightYellow
    local stormGradient = Colors.Gradients.StormBlue
    local overlaySun = Utils.overlay(sunGradient, Colors.White, 1)
    local overlayStorm = Utils.overlay(stormGradient, Colors.White, 1)
    local semiOverlaySun = Utils.overlay(sunGradient, Colors.White, 0.5)
    local semiOverlayStorm = Utils.overlay(stormGradient, Colors.White, 0.5)
    local weatherSpring = scope:Spring(scope:Value(0), 8)
    local pointerRotation = scope:Spring(scope:Value(0), 8)

    local gradient = scope:Switch(weather)({
        Default = sunGradient,
        Storm = stormGradient
    })
    local semiOverlayGradient = scope:Switch(weather)({
        Default = semiOverlaySun,
        Storm = semiOverlayStorm
    })
    local overlayGradient = scope:Switch(weather)({
        Default = overlaySun,
        Storm = overlayStorm
    })

    scope:Observer(weather):onBind(function()
        weatherSpring:addVelocity(5)
    end)
    scope:Observer(Shared.GameStates.CurrentWave):onChange(function()
        pointerRotation:addVelocity(720)
    end)

    return scope:ThemedBlock(Utils.merge(props, {
        Name = script.Name,

        [Keys.TooltipPosition] = Vector2.new(0, 0.5),
        [Keys.Tooltip] = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)

            return scope:BaseTooltip({
                Title = "Horde Wave",
                Subtitle = "Stage Mechanic",
                SubtitleGradient = overlayStorm,
                SubtitleGradientRotation = 90,
                Description = scope:Computed(function(use)
                    local stormInterval = use(stormInterval)
                    local stormDuration = use(stormDuration)
                    return `Every {stormInterval} waves, a Horde Wave tests your defenses, spawning a boss from each path and a {stormDuration}-wave storm that applies 1 Wet stack to all enemies every 10 seconds.`
                end),
                Gradient = overlayStorm
            })
        end,

        Content = {},
        Styling = {
            scope:Frame({
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Rotation = rotation,

                [Children] = {
                    scope:New "UIScale" {
                        Scale = scope:Lerp(1, 2, weatherSpring)
                    },
                    scope:UICorner({
                        CornerRadius = UDim.new(1, 0)
                    }),
                    scope:UIShadow({
                        Transparency = 0.5,
                        BlurRadius = UDim.new(0, 32)
                    }),
                    Outline = scope:Frame({
                        Size = UDim2.new(1, 6, 1, 6),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 0,
                        BackgroundColor3 = Colors.Black,
                        ZIndex = -50,

                        [Children] = {
                            scope:UICorner({
                                CornerRadius = UDim.new(1, 0)
                            })
                        }
                    }),
                    Sun = {
                        Overlay = scope:Frame({
                            Size = UDim2.fromScale(1, 1),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundTransparency = 0,
                            BackgroundColor3 = scope:Switch(weather)({
                                Default = Colors.LightGray,
                                Storm = Colors.Gray
                            }),
                            ZIndex = -20,

                            [Children] = {
                                scope:UICorner({
                                    CornerRadius = UDim.new(1, 0)
                                }),
                                scope:New "UIGradient" {
                                    Color = semiOverlaySun,
                                    Rotation = 45
                                }
                            }
                        }),
                        Fill = scope:Frame({
                            Size = UDim2.new(1, -16, 1, -16),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundTransparency = 0,
                            BackgroundColor3 = scope:Switch(weather)({
                                Default = Colors.LightGray,
                                Storm = Colors.Gray
                            }),
                            ZIndex = -10,

                            [Children] = {
                                scope:UICorner({
                                    CornerRadius = UDim.new(1, 0)
                                }),
                                scope:New "UIGradient" {
                                    Color = sunGradient,
                                    Rotation = 45
                                }
                            }
                        })
                    },

                    Storm = {
                        scope:New "CanvasGroup" {
                            Size = UDim2.fromScale(0.5, 1),
                            Position = UDim2.fromScale(1, 0),
                            AnchorPoint = Vector2.xAxis,
                            BackgroundTransparency = 1,

                            [Children] = {
                                Overlay = scope:Frame({
                                    Size = UDim2.fromScale(2, 1),
                                    Position = UDim2.fromScale(1, 0),
                                    AnchorPoint = Vector2.xAxis,
                                    BackgroundTransparency = 0,
                                    BackgroundColor3 = scope:Switch(weather)({
                                        Default = Colors.LightGray,
                                        Sunny = Colors.Gray
                                    }),

                                    [Children] = {
                                        scope:UICorner({
                                            CornerRadius = UDim.new(1, 0)
                                        }),
                                        scope:New "UIGradient" {
                                            Color = semiOverlayStorm,
                                            Transparency = NumberSequence.new({
                                                NumberSequenceKeypoint.new(0, 0),
                                                NumberSequenceKeypoint.new(0.5, 0),
                                                NumberSequenceKeypoint.new(0.501, 1),
                                                NumberSequenceKeypoint.new(1, 1)
                                            }),
                                            Rotation = 90
                                        },
                                        Fill = scope:Frame({
                                            Size = UDim2.new(1, -16, 1, -16),
                                            Position = UDim2.fromOffset(8, 8),
                                            BackgroundTransparency = 0,
                                            BackgroundColor3 = scope:Switch(weather)({
                                                Default = Colors.LightGray,
                                                Sunny = Colors.Gray
                                            }),

                                            [Children] = {
                                                scope:UICorner({
                                                    CornerRadius = UDim.new(1, 0)
                                                }),
                                                scope:New "UIGradient" {
                                                    Color = stormGradient,
                                                    Transparency = NumberSequence.new({
                                                        NumberSequenceKeypoint.new(0, 0),
                                                        NumberSequenceKeypoint.new(0.5, 0),
                                                        NumberSequenceKeypoint.new(0.501, 1),
                                                        NumberSequenceKeypoint.new(1, 1)
                                                    }),
                                                    Rotation = 90
                                                }
                                            }
                                        })
                                    }
                                })
                            }
                        }
                    },

                    Dividers = {
                        scope:Frame({
                            Size = UDim2.new(0, 2, 0.5, 0),
                            Position = UDim2.fromScale(0.5, 0),
                            AnchorPoint = Vector2.new(0.5, 0),
                            BackgroundTransparency = 0,
                            ZIndex = 10
                        }),
                        scope:Frame({
                            Size = UDim2.new(0.5, 0, 0, 2),
                            Position = UDim2.fromScale(1, 0.5),
                            AnchorPoint = Vector2.new(1, 0.5),
                            BackgroundTransparency = 0,
                            ZIndex = 10
                        })
                    },

                    Divisions = scope:Image({
                        Size = UDim2.fromScale(1, 1),
                        Image = "rbxassetid://89500934444341",
                        ZIndex = 20
                    }),

                    Current = {
                        scope:Frame({
                            Size = UDim2.fromOffset(54, 54),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundTransparency = 0,
                            BackgroundColor3 = Colors.Black,
                            ZIndex = 30,

                            [Children] = {
                                scope:UICorner({
                                    CornerRadius = UDim.new(1, 0)
                                })
                            }
                        }),
                        scope:Frame({
                            Size = UDim2.fromOffset(54 - 6, 54 - 6),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundTransparency = 0,
                            ZIndex = 40,

                            [Children] = {
                                scope:UICorner({
                                    CornerRadius = UDim.new(1, 0)
                                }),
                                scope:New "UIGradient" {
                                    Color = overlayGradient,
                                    Rotation = 45
                                }
                            }
                        }),
                        scope:Frame({
                            Size = UDim2.fromOffset(54 - 12, 54 - 12),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundTransparency = 0,
                            ZIndex = 40,

                            [Children] = {
                                scope:UICorner({
                                    CornerRadius = UDim.new(1, 0)
                                }),
                                scope:New "UIGradient" {
                                    Color = gradient,
                                    Rotation = 45
                                }
                            }
                        })
                    }
                }
            })
        },
        Overlay = {
            Pointer = scope:Icon_26px({
                Position = scope:Lerp(UDim2.new(0.5, 0, 0, -12), UDim2.new(0.5, 0, 0, -80), weatherSpring),
                AnchorPoint = Vector2.new(0.5, 0),
                Rotation = pointerRotation,
                Icon = Images.Icons_26px.ThickPointer,
                ImageGradient = gradient,
                GradientRotation = 45
            }),
            scope:Icon_26px({
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Icon = scope:Switch(weather)({
                    Default = Images.Icons_26px.InvertedSun,
                    Storm = Images.Icons_26px.InvertedRain
                }),
                ImageGradient = overlayGradient,

                [Children] = {
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Position = UDim2.fromScale(0.5, 1),
                        AnchorPoint = Vector2.new(0.5, 0),
                        Text = weather,
                        TextSize = 18,
                        TextGradient = overlayGradient,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        LayoutOrder = 10
                    })
                }
            }),
            scope:ThemedBlock({
                Position = UDim2.fromScale(1, 1),
                AnchorPoint = Vector2.new(1, 0.5),
                Theme = "Color",
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0,
                CornerRadius = UDim.new(1, 0),
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 6),
                LayoutOrder = 10,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 2),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 2),
                        PaddingBottom = UDim.new(0, 2)
                    },
                    NextIcon = scope:Icon_26px({
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Icon = scope:Switch(weather)({
                            Default = Images.Icons_26px.InvertedRain,
                            Storm = Images.Icons_26px.InvertedSun
                        }),
                        ImageGradient = scope:Switch(weather)({
                            Default = overlayStorm,
                            Storm = overlaySun
                        })
                    }),
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Computed(function(use)
                            local weather = use(weather)
                            local wavesLeft = use(wavesLeft)
                            local nextWeather = if weather == "Sunny" then "Storm" else "Sunny"
                            return `{nextWeather} in {wavesLeft} waves`
                        end),
                        TextSize = 16,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        LayoutOrder = 10
                    })
                }
            }),

            scope:Computed(function(use, scope: typeof(scope))
                local weather = use(weather)

                return scope:SparkleRing({
                    Size = UDim2.fromScale(1.5, 1.5),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Gradient = overlayGradient,
                    ZIndex = 20
                })
            end)
        }
    }))
end
