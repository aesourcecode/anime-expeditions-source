local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    ButtonBase = require(Package.Components.ButtonBase),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GradientShine = require(Package.Components.Effects.GradientShine)
}

type Properties = {
    Act: Fusion.UsedAs<number>,
    Skipper: Fusion.UsedAs<boolean>?,
    Infinite: Fusion.UsedAs<boolean>?,
    Difficulty: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>,
    Selected: Fusion.UsedAs<boolean>,
    Outlined: Fusion.UsedAs<boolean>,
    Completed: Fusion.UsedAs<boolean>,
    Locked: Fusion.UsedAs<boolean>,
    [any]: any
}

local CORNER_RADIUS = UDim.new(0, 10)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local hasDifficulty = scope:Computed(function(use, scope: typeof(scope))
        return type(use(props.Difficulty)) == "string"
    end)

    return scope:ButtonBase({
        Size = props.Size or UDim2.fromOffset(72, 72),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint or Vector2.zero,
        Selected = props.Selected,
        LayoutOrder = props.LayoutOrder,
        Active = props.Active,
        ZIndex = props.ZIndex,

        [OnEvent("Activated")] = props[OnEvent("Activated")],
        [Keys.Tooltip] = props[Keys.Tooltip],

        [Children] = scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Colors.Black,
            BackgroundTransparency = 0.25,

            [Children] = {
                props[Children],

                scope:New "UICorner" {
                    CornerRadius = CORNER_RADIUS
                },

                Selected = scope:Computed(function(use, scope: typeof(scope))
                    if use(props.Selected) then
                        local _osClock = scope:OsClock(1 / 60)

                        return scope:New "Frame" {
                            Size = UDim2.new(1, -6, 1, -6),
                            Position = UDim2.fromOffset(3, 3),
                            BackgroundTransparency = 0.5,

                            [Children] = {
                                scope:GradientShine({
                                    Color = scope:ScrollingGradient({
                                        ColorSequence = props.Gradient
                                    }),
                                    Speed = 0.5,
                                    Interval = 1,
                                    Rotation = -90
                                }),
                                scope:New "UICorner" {
                                    CornerRadius = CORNER_RADIUS - UDim.new(0, 3)
                                }
                            }
                        }
                    end
                end),

                Outlined = scope:Computed(function(use, scope: typeof(scope))
                    if use(props.Outlined) then
                        return scope:Stroke({
                            Thickness = 2,
                            Color = Colors.White,
                            Transparency = 0.25,
                            CornerRadius = CORNER_RADIUS
                        })
                    end
                end),

                Completed = scope:Computed(function(use, scope: typeof(scope))
                    if use(props.Completed) then
                        return scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundColor3 = Color3.new(),
                            BackgroundTransparency = 0.5,
                            ZIndex = 10,

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = CORNER_RADIUS
                                },
                                scope:New "ImageLabel" {
                                    Size = UDim2.fromOffset(26, 26),
                                    Position = UDim2.fromScale(0.8, 0.2),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    BackgroundTransparency = 1,
                                    Image = Images.Icons_26px.Check,
                                    ImageTransparency = 0.25,
                                    ScaleType = Enum.ScaleType.Fit
                                }
                            }
                        }
                    end
                end),
                Locked = scope:Computed(function(use, scope: typeof(scope))
                    if use(props.Locked) then
                        return scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 0.75,
                            BackgroundColor3 = Colors.Black,
                            ZIndex = 50,

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = CORNER_RADIUS
                                }
                                -- scope:New "ImageLabel" { Size = UDim2.fromOffset(26,
                                -- 26), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint =
                                -- Vector2.new(0.5, 0.5), BackgroundTransparency = 1,
                                -- Image = Images.Icons_26px.Locked, ScaleType =
                                -- Enum.ScaleType.Fit, ZIndex = 5,

                                --  [Children] = scope:New "UIGradient" { Color =
                                --  scope:ScrollingGradient { ColorSequence =
                                --  props.Gradient, }, Rotation = 90, }, },
                            }
                        }
                    end
                end),

                Disabled = scope:Computed(function(use, scope: typeof(scope))
                    if use(props.Disabled) then
                        return scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundColor3 = Color3.new(),
                            BackgroundTransparency = 0.5,
                            ZIndex = 10,

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = CORNER_RADIUS
                                }
                            }
                        }
                    end
                end),

                ActLabel = scope:Computed(function(use, scope: typeof(scope))
                    if not use(props.Skipper) and not use(props.Infinite) then
                        return scope:StyledTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Text = props.Act,
                            TextSize = 24,
                            TextGradient = scope:ScrollingGradient({
                                ColorSequence = props.Gradient
                            }),
                            ZIndex = 6
                        })
                    end
                end),
                InfiniteIcon = scope:Computed(function(use, scope: typeof(scope))
                    if use(props.Infinite) then
                        return scope:New "ImageLabel" {
                            Size = UDim2.fromOffset(32, 32),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundTransparency = 1,
                            Image = Images.Icons_26px.Infinity,
                            ScaleType = Enum.ScaleType.Fit,
                            ZIndex = 6,

                            [Children] = scope:New "UIGradient" {
                                Color = scope:ScrollingGradient({
                                    ColorSequence = props.Gradient
                                }),
                                Rotation = 90
                            }
                        }
                    end
                end),
                SkipperIcon = scope:Computed(function(use, scope: typeof(scope))
                    if use(props.Skipper) then
                        return scope:New "ImageLabel" {
                            Size = UDim2.fromOffset(32, 32),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundTransparency = 1,
                            Image = "rbxassetid://81216473927898",
                            ScaleType = Enum.ScaleType.Fit,
                            ZIndex = 6
                        }
                    end
                end),

                DifficultyIcon = scope:Computed(function(use, scope: typeof(scope))
                    if use(hasDifficulty) then
                        return scope:New "ImageLabel" {
                            Size = UDim2.fromOffset(32, 32),
                            Position = UDim2.fromScale(0.5, 0.15),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundTransparency = 1,
                            Image = scope:Fallback(scope:KeyOf(Images.MiniDifficultyIcons, props.Difficulty), ""),
                            ImageTransparency = 0,
                            ScaleType = Enum.ScaleType.Fit,
                            ZIndex = 5,

                            [Children] = scope:New "UIGradient" {
                                Color = scope:ScrollingGradient({
                                    ColorSequence = props.Gradient
                                }),
                                Rotation = 90
                            }
                        }
                    end
                end),

                BackgroundGradient = scope:New "Frame" {
                    Size = UDim2.new(1, -14, 1, -14),
                    Position = UDim2.fromOffset(7, 7),
                    BackgroundTransparency = scope:Spring(
                        scope:Computed(function(use, scope: typeof(scope))
                            return if use(props.Selected) then 0.25 else 0.75
                        end),
                        15
                    ),

                    [Children] = {
                        scope:New "UIGradient" {
                            Color = scope:ScrollingGradient({
                                ColorSequence = props.Gradient
                            }),
                            Transparency = NumberSequence.new(1, 0),
                            Rotation = 90
                        },
                        scope:New "UICorner" {
                            CornerRadius = CORNER_RADIUS - UDim.new(0, 6)
                        }
                    }
                },
                InnerStroke = scope:New "Frame" {
                    Size = UDim2.new(1, -10, 1, -10),
                    Position = UDim2.fromOffset(5, 5),
                    BackgroundTransparency = 1,

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = CORNER_RADIUS - UDim.new(0, 5)
                        },
                        scope:New "UIStroke" {
                            Color = Colors.White,
                            Thickness = 3,
                            Transparency = 0.5,

                            [Children] = scope:New "UIGradient" {
                                Color = scope:ScrollingGradient({
                                    ColorSequence = props.Gradient
                                }),
                                Rotation = -90
                            }
                        }
                    }
                }
            }
        }
    })
end
