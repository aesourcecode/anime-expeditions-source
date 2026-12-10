local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    Prompt = require(Package.Components.Base.Prompt),
    Stroke = require(Package.Components.Base.Stroke),
    ButtonBase = require(Package.Components.Base.Button),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    ThrottledModel = require(Package.Components.Base.ThrottledModel),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    EmoteProcessor = require(Package.Components.Processors.Asset.Emote),
    PlayerModel = require(Package.Components.Processors.PlayerModel)
}

type Properties = {
    Emote: Fusion.UsedAs<string?>,
    Index: Fusion.UsedAs<number>,
    Editing: Fusion.UsedAs<boolean>?,
    Equipping: Fusion.UsedAs<boolean>?,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(1, 0),
    DisableScaling = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local promptScope = scope

    -- States
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button, 45, 1)
    local anchorPoint = scope:Switch(props.Index)({
        [1] = Vector2.zero,
        [2] = Vector2.xAxis,
        [3] = Vector2.yAxis,
        [4] = Vector2.one
    })

    local emoteStates = scope:EmoteProcessor({
        Asset = props.Emote
    })
    local hasEmote = scope:IsValid(props.Emote)

    -- Viewport/Model
    local localPlayer = Players.LocalPlayer
    local playerModel = scope:PlayerModel(localPlayer.UserId)

    -- Styling
    local intro = scope:Intro(20)
    local transparency = scope:Lerp(1, 0, intro)
    local fill = scope:Value()

    local strokeThickness = scope:Lerp(2, 4, buttonStates.HoverSpring)
    local strokeColor = Colors.White
    local strokeGradient = scope:Switch(hasEmote)({
        [false] = ColorSequence.new(Colors.DarkGray),
        [true] = scope:Switch(buttonStates.Hovering)({
            [false] = ColorSequence.new(Colors.DarkGray),
            [true] = emoteStates.Gradient
        })
    })

    -- Functions
    local shineRotation = scope:Switch(props.Index)({
        [1] = 225,
        [2] = 315,
        [3] = 135,
        [4] = 45
    })
    local function shine()
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.5,
            Gradient = emoteStates.Gradient,
            Lifetime = 1,
            Rotation = shineRotation,
            CornerRadius = props.CornerRadius,
            ZIndex = 4,
            Parent = fill
        })
    end
    scope:Observer(buttonStates.Hovering):onChange(function()
        if peek(buttonStates.Hovering) and peek(hasEmote) then
            shine()
        end
    end)

    return button:set(scope:ButtonBase(Utils.merge(props, {
        Size = scope:Lerp(UDim2.fromOffset(320, 320), UDim2.fromOffset(360, 360), buttonStates.Spring),
        Position = scope:Computed(function(use, scope: typeof(scope))
            local anchorPoint = use(anchorPoint) or Vector2.zero
            local offset = anchorPoint - Vector2.new(0.5, 0.5)
            return UDim2.new(0.5, offset.X * 24, 0.5, offset.Y * 24)
        end),
        AnchorPoint = scope:Computed(function(use, scope: typeof(scope))
            local anchorPoint = use(anchorPoint) or Vector2.zero
            return Vector2.new(1 - anchorPoint.X, 1 - anchorPoint.Y)
        end),

        Content = {

            scope:New "UIScale" {
                Scale = scope:Lerp(0.75, 1, intro)
            },

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Position = scope:Computed(function(use, scope: typeof(scope))
                    local anchorPoint = use(anchorPoint) or Vector2.zero
                    return UDim2.fromScale(1 - anchorPoint.X, 1 - anchorPoint.Y)
                end),
                AnchorPoint = scope:Computed(function(use, scope: typeof(scope))
                    local anchorPoint = use(anchorPoint) or Vector2.zero
                    return Vector2.new(1 - anchorPoint.X, 1 - anchorPoint.Y)
                end),
                ZIndex = 10,

                [Children] = {
                    HoverStroke = scope:Computed(function(use, scope: typeof(scope))
                        if use(buttonStates.Hovering) then
                            return scope:New "Frame" {
                                Size = scope:Lerp(
                                    UDim2.fromScale(1, 1),
                                    UDim2.new(1, 4, 1, 4),
                                    buttonStates.HoverSpring
                                ),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundTransparency = 1,
                                ClipsDescendants = true,
                                Visible = buttonStates.Hovering,
                                ZIndex = -90,

                                [Children] = {
                                    Edges = scope:New "Frame" {
                                        Size = UDim2.fromScale(1, 1),
                                        BackgroundTransparency = 1,
                                        ZIndex = 15,

                                        [Children] = {
                                            scope:New "Frame" {
                                                Size = scope:Computed(function(use, scope: typeof(scope))
                                                    local strokeThickness = 2
                                                    return UDim2.new(1, 0, 0, strokeThickness)
                                                end),
                                                Position = scope:Computed(function(use, scope: typeof(scope))
                                                    local anchorPoint = use(anchorPoint) or Vector2.zero
                                                    return UDim2.new(anchorPoint.X, 0, 1 - anchorPoint.Y, 0)
                                                end),
                                                AnchorPoint = scope:Computed(function(use, scope: typeof(scope))
                                                    local anchorPoint = use(anchorPoint) or Vector2.zero
                                                    return Vector2.new(anchorPoint.X, 1 - anchorPoint.Y)
                                                end),
                                                BackgroundColor3 = strokeColor,
                                                BackgroundTransparency = transparency
                                            },
                                            scope:New "Frame" {
                                                Size = scope:Computed(function(use, scope: typeof(scope))
                                                    local strokeThickness = 2
                                                    return UDim2.new(0, strokeThickness, 1, 0)
                                                end),
                                                Position = scope:Computed(function(use, scope: typeof(scope))
                                                    local anchorPoint = use(anchorPoint) or Vector2.zero
                                                    return UDim2.new(1 - anchorPoint.X, 0, anchorPoint.Y, 0)
                                                end),
                                                AnchorPoint = scope:Computed(function(use, scope: typeof(scope))
                                                    local anchorPoint = use(anchorPoint) or Vector2.zero
                                                    return Vector2.new(1 - anchorPoint.X, anchorPoint.Y)
                                                end),
                                                BackgroundColor3 = strokeColor,
                                                BackgroundTransparency = transparency
                                            }
                                        }
                                    },
                                    Stroke = scope:New "Frame" {
                                        Size = UDim2.fromScale(2, 2),
                                        Position = scope:Computed(function(use, scope: typeof(scope))
                                            local anchorPoint = use(anchorPoint) or Vector2.zero
                                            return UDim2.fromScale(anchorPoint.X, anchorPoint.Y)
                                        end),
                                        AnchorPoint = anchorPoint,
                                        BackgroundTransparency = 1,
                                        ZIndex = 10,

                                        [Children] = {
                                            scope:New "UICorner" {
                                                CornerRadius = props.CornerRadius
                                            },
                                            scope:Stroke({
                                                Color = strokeColor,
                                                Thickness = 2,
                                                Inset = 2,
                                                Transparency = transparency,
                                                CornerRadius = props.CornerRadius
                                            })
                                        }
                                    }
                                }
                            }
                        end
                    end),
                    Text = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Position = scope:Computed(function(use, scope: typeof(scope))
                            local anchorPoint = use(anchorPoint) or Vector2.zero
                            return UDim2.new(
                                1 - anchorPoint.X,
                                (2 * anchorPoint.X - 1) * -16,
                                1 - anchorPoint.Y,
                                (2 * anchorPoint.Y - 1) * 16
                            )
                        end),
                        AnchorPoint = scope:Computed(function(use, scope: typeof(scope))
                            local anchorPoint = use(anchorPoint) or Vector2.zero
                            return Vector2.new(1 - anchorPoint.X, 1 - anchorPoint.Y)
                        end),
                        Padding = UDim.new(0, 2),
                        ZIndex = 100,

                        [Children] = {
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = scope:Fallback(emoteStates.Name, "Empty"),
                                TextGradient = emoteStates.Gradient,
                                TextSize = 32,
                                TextTransparency = scope:Lerp(
                                    1,
                                    scope:Switch(hasEmote)({
                                        [false] = 0.5,
                                        [true] = 0
                                    }),
                                    intro
                                ),
                                StrokeTransparency = transparency
                            }),
                            Play = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasEmote) and not use(props.Editing) and not use(props.Equipping) then
                                    return scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = "Click to Play",
                                        TextSize = 22,
                                        TextTransparency = scope:Lerp(
                                            1,
                                            scope:Lerp(0.25, 0, buttonStates.HoverSpring),
                                            intro
                                        ),
                                        StrokeTransparency = transparency,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                        LayoutOrder = 10
                                    })
                                end
                            end),
                            Equipping = scope:Computed(function(use, scope: typeof(scope))
                                if use(props.Equipping) then
                                    return scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:Switch(hasEmote)({
                                            [false] = "Click to Equip",
                                            [true] = "Click to Replace"
                                        }),
                                        TextSize = 22,
                                        TextTransparency = scope:Lerp(
                                            1,
                                            scope:Lerp(0.25, 0, buttonStates.HoverSpring),
                                            intro
                                        ),
                                        StrokeTransparency = transparency,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                        LayoutOrder = 10
                                    })
                                end
                            end),
                            Editing = scope:Computed(function(use, scope: typeof(scope))
                                if use(props.Editing) then
                                    return scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:Switch(hasEmote)({
                                            [true] = "Click to Remove"
                                        }),
                                        TextSize = 22,
                                        TextTransparency = scope:Lerp(
                                            1,
                                            scope:Lerp(0.25, 0, buttonStates.HoverSpring),
                                            intro
                                        ),
                                        StrokeTransparency = transparency,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                        LayoutOrder = 10
                                    })
                                end
                            end)
                        }
                    }),
                    Preview = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasEmote) then
                            return scope:ModelDisplay({
                                Size = UDim2.fromScale(1, 1),
                                Position = scope:Computed(function(use, scope: typeof(scope))
                                    local anchorPoint = use(anchorPoint) or Vector2.zero
                                    return UDim2.new(
                                        1 - anchorPoint.X,
                                        (2 * anchorPoint.X - 1) * -16,
                                        1 - anchorPoint.Y,
                                        (2 * anchorPoint.Y - 1) * -16
                                    )
                                end),
                                AnchorPoint = scope:Computed(function(use, scope: typeof(scope))
                                    local anchorPoint = use(anchorPoint) or Vector2.zero
                                    return Vector2.new(1 - anchorPoint.X, 1 - anchorPoint.Y)
                                end),
                                Model = playerModel,
                                Animation = emoteStates.Animation,
                                CameraDistance = scope:Lerp(12, 10, buttonStates.HoverSpring),
                                ImageTransparency = scope:Lerp(0.25, 0, buttonStates.HoverSpring),
                                IntroSpring = scope:Intro(12),
                                GradientTransparency = NumberSequence.new({
                                    NumberSequenceKeypoint.new(0, 0),
                                    NumberSequenceKeypoint.new(0.6, 0),
                                    NumberSequenceKeypoint.new(0.8, 1),
                                    NumberSequenceKeypoint.new(1, 1)
                                }),
                                ZIndex = 10,

                                [Children] = {
                                    scope:Shine({
                                        Size = scope:Lerp(
                                            UDim2.fromScale(1.25, 1.25),
                                            UDim2.fromScale(1.75, 1.75),
                                            buttonStates.Spring
                                        ),
                                        Gradient = emoteStates.Gradient,
                                        Transparency = scope:Lerp(1, 0, buttonStates.HoverSpring),
                                        StaticGradient = true,
                                        TransparencyGradient = NumberSequence.new({
                                            NumberSequenceKeypoint.new(0, 0),
                                            NumberSequenceKeypoint.new(0.3, 0),
                                            NumberSequenceKeypoint.new(0.7, 1),
                                            NumberSequenceKeypoint.new(1, 1)
                                        }),
                                        GradientRotation = 90,
                                        ZIndex = -100
                                    })
                                }
                            })
                        end
                    end),
                    Styling = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        ClipsDescendants = true,
                        ZIndex = -100,

                        [Children] = {
                            HorizontalStroke = scope:New "Frame" {
                                Size = scope:Computed(function(use, scope: typeof(scope))
                                    local strokeThickness = use(strokeThickness)
                                    return UDim2.new(1, 0, 0, strokeThickness)
                                end),
                                Position = scope:Computed(function(use, scope: typeof(scope))
                                    local anchorPoint = use(anchorPoint) or Vector2.zero
                                    return UDim2.new(anchorPoint.X, 0, 1 - anchorPoint.Y, 0)
                                end),
                                AnchorPoint = scope:Computed(function(use, scope: typeof(scope))
                                    local anchorPoint = use(anchorPoint) or Vector2.zero
                                    return Vector2.new(anchorPoint.X, 1 - anchorPoint.Y)
                                end),
                                BackgroundColor3 = strokeColor,
                                BackgroundTransparency = transparency,

                                [Children] = scope:New "UIGradient" {
                                    Color = scope:ScrollingGradient({
                                        ColorSequence = strokeGradient,
                                        Keypoints = 3
                                    }),
                                    Rotation = 180
                                }
                            },
                            VerticalStroke = scope:New "Frame" {
                                Size = scope:Computed(function(use, scope: typeof(scope))
                                    local strokeThickness = use(strokeThickness)
                                    return UDim2.new(0, strokeThickness, 1, 0)
                                end),
                                Position = scope:Computed(function(use, scope: typeof(scope))
                                    local anchorPoint = use(anchorPoint) or Vector2.zero
                                    return UDim2.new(1 - anchorPoint.X, 0, anchorPoint.Y, 0)
                                end),
                                AnchorPoint = scope:Computed(function(use, scope: typeof(scope))
                                    local anchorPoint = use(anchorPoint) or Vector2.zero
                                    return Vector2.new(1 - anchorPoint.X, anchorPoint.Y)
                                end),
                                BackgroundColor3 = strokeColor,
                                BackgroundTransparency = transparency,

                                [Children] = scope:New "UIGradient" {
                                    Color = scope:ScrollingGradient({
                                        ColorSequence = strokeGradient,
                                        Keypoints = 3
                                    }),
                                    Rotation = -90
                                }
                            },
                            Stroke = scope:New "Frame" {
                                Size = UDim2.fromScale(2, 2),
                                Position = scope:Computed(function(use, scope: typeof(scope))
                                    local anchorPoint = use(anchorPoint) or Vector2.zero
                                    return UDim2.fromScale(anchorPoint.X, anchorPoint.Y)
                                end),
                                AnchorPoint = anchorPoint,
                                BackgroundTransparency = 1,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius
                                    },
                                    scope:Stroke({
                                        Color = strokeColor,
                                        Thickness = scope:Lerp(6, 16, buttonStates.HoverSpring),
                                        Inset = scope:Lerp(6, 16, buttonStates.HoverSpring),
                                        Transparency = transparency,
                                        CornerRadius = props.CornerRadius,

                                        [Children] = scope:New "UIGradient" {
                                            Color = scope:ScrollingGradient({
                                                ColorSequence = strokeGradient
                                            }),
                                            Rotation = 45
                                        }
                                    })
                                }
                            },
                            Fill = fill:set(scope:New "Frame" {
                                Size = UDim2.fromScale(2, 2),
                                Position = scope:Computed(function(use, scope: typeof(scope))
                                    local anchorPoint = use(anchorPoint) or Vector2.zero
                                    return UDim2.fromScale(anchorPoint.X, anchorPoint.Y)
                                end),
                                AnchorPoint = anchorPoint,
                                BackgroundTransparency = scope:Lerp(
                                    1,
                                    scope:Lerp(0.1, 0, buttonStates.HoverSpring),
                                    intro
                                ),
                                BackgroundColor3 = Colors.Black,
                                ZIndex = -10,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius
                                    }
                                }
                            })
                        }
                    }
                }
            }
        }
    })))
end
