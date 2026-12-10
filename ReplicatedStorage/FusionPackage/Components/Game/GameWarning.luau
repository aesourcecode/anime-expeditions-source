local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Image = require(Package.Components.Base.Image),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipeGradient = require(Package.Components.Effects.ShineSwipeGradient),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GradientShine = require(Package.Components.Effects.GradientShine),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    ShineDecal = require(Package.Components.Decals.ShineDecal),
    Pointer = require(Package.Components.Decals.Pointer),
    Wind = require(Package.Components.Decals.Wind),
    Checkered = require(Package.Components.Patterns.Checkered),
    Striped = require(Package.Components.Patterns.Striped)
}

type Properties = {
    Text: Fusion.UsedAs<string>?,
    SubText: Fusion.UsedAs<string>?,
    Label: Fusion.UsedAs<string>?,
    StartTime: Fusion.UsedAs<number>?,
    EndTime: Fusion.UsedAs<number>?,
    Icon: Fusion.UsedAs<keyof<typeof(Images.WarningIcons)>>?,
    Color: Fusion.UsedAs<Color3>?,
    UseOsTime: Fusion.UsedAs<boolean>?,
    PersistAfterGameEnd: boolean?,
    [any]: any
}
local DefaultProperties: Properties = {
    Label = "WARNING!",
    Color = Colors.DeepRed:Lerp(Colors.Black, 0.1)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local gameStates = Shared.GameStates
    local timeState = scope:Switch(props.UseOsTime)({
        Default = gameStates.GameTime,
        [true] = scope:ServerTime()
    })
    local timeLeft = scope:Computed(function(use, scope: typeof(scope))
        local gameTime = use(timeState) or os.time()
        local endTime = use(props.EndTime) or gameTime
        return math.max(endTime - gameTime, 0)
    end)
    local hasProgress = scope:IsValid(props.StartTime)
    local progress = scope:Computed(function(use, scope: typeof(scope))
        local startTime = use(props.StartTime)
        if startTime then
            local gameTime = use(timeState) or os.time()
            local endTime = use(props.EndTime) or gameTime + 1

            local duration = endTime - startTime
            local timeLeft = math.max(endTime - gameTime, 0)
            return math.clamp(1 - timeLeft / duration, 0, 1)
        end
        return 0
    end)
    local hasEnded = scope:IsEqual(timeLeft, 0)
    local hasSubText = scope:IsValid(props.SubText)

    -- Styling
    local deviceScale = scope:DeviceScale()
    local osClock = scope:OsClock(false)
    local clockAlpha = scope:Computed(function(use, scope: typeof(scope))
        return use(osClock) * 2 % 1
    end)

    local outro = scope:Intro(12, 1, nil, hasEnded)
    local intro = scope:Intro(8, 1, 0.1)
    local bounceIntro = scope:Intro(6, 0.5, 0.1)
    local alpha = scope:Lerp(intro, 0, outro)
    local transparency = scope:Lerp(1, 0, alpha)

    local rotation = scope:Value(0)
    local _rotationSpring = scope:Spring(rotation, 12)

    scope:Observer(timeLeft):onChange(function()
        rotation:set(peek(rotation) + 22.5)
    end)
    scope:Observer(hasEnded):onChange(function()
        table.insert(
            scope,
            task.delay(1, function()
                scope:doCleanup()
            end)
        )
    end)
    if props.PersistAfterGameEnd then
        scope:Observer(Shared.IsGameActive):onChange(function()
            if peek(Shared.IsGameActive) then
                scope:doCleanup()
            end
        end)
    else
        scope:Observer(gameStates.GameIncrement):onChange(function()
            scope:doCleanup()
        end)
    end

    return scope:StyledBlock({
        Size = UDim2.fromOffset(640, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Rotation = scope:Lerp(-45, 0, bounceIntro),
        Position = scope:Lerp(UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.5, 0.25), intro),
        AnchorPoint = Vector2.new(0.5, 0.5),
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Parent = props.Parent,

        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 24),
                PaddingBottom = UDim.new(0, 24)
            },
            Header = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,

                [Children] = {
                    Icon = scope:Image({
                        Size = UDim2.fromOffset(64, 64),
                        Image = scope:Switch(props.Icon)(Images.WarningIcons, Images.WarningIcons.Hazard),
                        ImageColor3 = Colors.Black,
                        ImageTransparency = scope:Lerp(1, 0.25, alpha),
                        ScaleType = Enum.ScaleType.Fit,

                        [Children] = {
                            Shine = scope:Image({
                                Size = UDim2.fromScale(1, 1),
                                Image = scope:Switch(props.Icon)(Images.WarningIcons, Images.WarningIcons.Hazard),
                                ImageColor3 = props.Color,
                                ImageTransparency = transparency,
                                ScaleType = Enum.ScaleType.Fit,

                                [Children] = scope:GradientShine({
                                    Speed = 0.25,
                                    Interval = 0.4,
                                    Rotation = -90
                                })
                            })
                        }
                    }),
                    Label = scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = props.Label,
                        TextSize = 20,
                        TextColor3 = Colors.Black,
                        TextTransparency = scope:Lerp(1, 0.25, alpha),
                        StrokeTransparency = 1,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        LayoutOrder = 10
                    })
                }
            }),
            Text = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingBottom = UDim.new(0, 12)
                    },
                    Text = scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = props.Text,
                        TextSize = 32,
                        TextColor3 = Colors.BrightYellow,
                        TextTransparency = transparency,
                        StrokeTransparency = transparency,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                    }),
                    SubText = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasSubText) then
                            return scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = props.SubText,
                                TextSize = 20,
                                TextTransparency = transparency,
                                StrokeTransparency = transparency,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                LayoutOrder = 10
                            })
                        end
                    end)
                }
            }),
            Timer = scope:Computed(function(use, scope: typeof(scope))
                if use(hasProgress) then
                    return scope:StyledBlock({
                        Size = UDim2.fromOffset(320, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 100,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 4),
                                PaddingBottom = UDim.new(0, 4),
                                PaddingLeft = UDim.new(0, 8),
                                PaddingRight = UDim.new(0, 12)
                            },
                            scope:Icon_26px({
                                Size = UDim2.fromOffset(18, 18),
                                Icon = Images.Icons_26px.Clock,
                                ImageColor3 = Colors.BrightYellow,
                                ImageTransparency = transparency
                            }),
                            scope:New "Frame" {
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                BackgroundTransparency = scope:Lerp(1, 0.5, alpha),
                                BackgroundColor3 = Colors.Black,
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = UDim.new(1, 0)
                                    },
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 3),
                                        PaddingBottom = UDim.new(0, 3),
                                        PaddingLeft = UDim.new(0, 3),
                                        PaddingRight = UDim.new(0, 3)
                                    },
                                    scope:New "Frame" {
                                        Size = scope:Spring(
                                            scope:Computed(function(use, scope: typeof(scope))
                                                local progress = use(progress)
                                                return UDim2.new(1 - progress, 0, 0, 4)
                                            end),
                                            12
                                        ),
                                        BackgroundTransparency = transparency,
                                        BackgroundColor3 = Colors.BrightYellow,

                                        [Children] = {
                                            scope:New "UICorner" {
                                                CornerRadius = UDim.new(1, 0)
                                            }
                                        }
                                    }
                                }
                            },
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Output(string.format, "%i s", timeLeft),
                                TextSize = 16,
                                TextColor3 = Colors.BrightYellow,
                                TextTransparency = transparency,
                                StrokeTransparency = scope:Lerp(1, 0.5, alpha),
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                LayoutOrder = 5
                            })
                        },
                        Styling = scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundColor3 = Colors.Black,
                            BackgroundTransparency = scope:Lerp(1, 0.5, alpha),

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = UDim.new(1, 0)
                                },
                                scope:Stroke({
                                    Thickness = 3,
                                    Inset = 3,
                                    Transparency = scope:Lerp(1, 0.5, alpha),
                                    CornerRadius = UDim.new(1, 0)
                                })
                            }
                        }
                    })
                end
            end)
        },
        Styling = {
            scope:ShineDecal({
                Size = scope:Lerp(UDim2.fromScale(1, 0.5), UDim2.fromScale(1, 1), alpha),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = props.Color,
                BackgroundTransparency = scope:Lerp(1, 0.25, alpha),
                ImageColor3 = props.Color,
                ImageTransparency = scope:Lerp(1, 0.25, alpha),
                ZIndex = -100,

                [Children] = {
                    scope:New "UIGradient" {
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 1),
                            NumberSequenceKeypoint.new(0.5, 0),
                            NumberSequenceKeypoint.new(1, 1)
                        })
                    },
                    scope:New "UIStroke" {
                        Thickness = 3,
                        Transparency = scope:Lerp(1, 0.25, alpha),

                        [Children] = scope:New "UIGradient" {
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 1),
                                NumberSequenceKeypoint.new(0.5, 0),
                                NumberSequenceKeypoint.new(1, 1)
                            })
                        }
                    },
                    scope:Striped({
                        Size = UDim2.new(1, 0, 0, 12),
                        Position = scope:Lerp(UDim2.fromOffset(-10, 6), UDim2.fromOffset(10, 6), clockAlpha),
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = scope:Lerp(1, 0.75, alpha),
                        ImageColor3 = props.Color,
                        ImageTransparency = transparency,

                        [Children] = {
                            scope:New "UIGradient" {
                                Transparency = NumberSequence.new({
                                    NumberSequenceKeypoint.new(0, 1),
                                    NumberSequenceKeypoint.new(0.5, 0),
                                    NumberSequenceKeypoint.new(1, 1)
                                })
                            },
                            scope:New "UIStroke" {
                                Thickness = 3,
                                Transparency = scope:Lerp(1, 0.75, alpha),

                                [Children] = scope:New "UIGradient" {
                                    Transparency = NumberSequence.new({
                                        NumberSequenceKeypoint.new(0, 1),
                                        NumberSequenceKeypoint.new(0.5, 0),
                                        NumberSequenceKeypoint.new(1, 1)
                                    })
                                }
                            }
                        }
                    }),
                    scope:Striped({
                        Size = UDim2.new(1, 0, 0, 12),
                        Position = scope:Lerp(UDim2.new(0, -10, 1, -6), UDim2.new(0, 10, 1, -6), clockAlpha),
                        AnchorPoint = Vector2.yAxis,
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = scope:Lerp(1, 0.75, alpha),
                        ImageColor3 = props.Color,
                        ImageTransparency = transparency,

                        [Children] = {
                            scope:New "UIGradient" {
                                Transparency = NumberSequence.new({
                                    NumberSequenceKeypoint.new(0, 1),
                                    NumberSequenceKeypoint.new(0.5, 0),
                                    NumberSequenceKeypoint.new(1, 1)
                                })
                            },
                            scope:New "UIStroke" {
                                Thickness = 3,
                                Transparency = scope:Lerp(1, 0.75, alpha),

                                [Children] = scope:New "UIGradient" {
                                    Transparency = NumberSequence.new({
                                        NumberSequenceKeypoint.new(0, 1),
                                        NumberSequenceKeypoint.new(0.5, 0),
                                        NumberSequenceKeypoint.new(1, 1)
                                    })
                                }
                            }
                        }
                    })
                }
            })
        },
        Overlay = scope:SparkleRing({
            Size = UDim2.fromScale(1.5, 1.5),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            ImageTransparency = 0.25,
            ImageColor3 = props.Color,
            Delay = 0.1,
            ZIndex = 5
        }),
        [Children] = scope:New "UIScale" {
            Scale = deviceScale
        }
    })
end
