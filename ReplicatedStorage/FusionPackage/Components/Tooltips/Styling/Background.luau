local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    UIStroke = require(Package.Components.Base.UIStroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    ShineDecal = require(Package.Components.Decals.ShineDecal),
    BorderGlow = require(Package.Components.Decals.BorderGlow),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingStars = require(Package.Components.Effects.ScrollingStars),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    Gradient: Fusion.UsedAs<ColorSequence>,
    BackgroundTransparency: Fusion.UsedAs<number>?,
    StrokeTransparency: Fusion.UsedAs<number>?,
    GradientTransparency: Fusion.UsedAs<number>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    Shiny: Fusion.UsedAs<boolean>?,
    [any]: any
}
local DefaultProperties: Properties = {
    BackgroundTransparency = 0,
    StrokeTransparency = 0,
    GradientTransparency = 0.85
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local cornerRadius = props.CornerRadius or Constants.CornerRadius.Tooltip
    local gradient = scope:ScrollingGradient({
        ColorSequence = props.Gradient,
        Keypoints = 4
    })

    return scope:Sizeless({
        ZIndex = -1000,

        [Children] = {
            props[Children],

            Fill = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = props.BackgroundTransparency,
                ZIndex = -1000,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = cornerRadius
                    },
                    Stroke = scope:UIStroke({
                        Thickness = 3,
                        Transparency = props.StrokeTransparency,
                        CornerRadius = cornerRadius
                    }),
                    scope:UIStroke({
                        BorderOffset = UDim.new(0, -4),
                        Thickness = 4,
                        Transparency = 0.95,
                        CornerRadius = cornerRadius,
                        Color = Colors.White,
                        ZIndex = 100,

                        [Children] = scope:New "UIGradient" {
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 0),
                                NumberSequenceKeypoint.new(0.5, 1),
                                NumberSequenceKeypoint.new(1, 0)
                            }),
                            Rotation = 90
                        }
                    }),
                    scope:UIStroke({
                        BorderOffset = UDim.new(0, -1),
                        Inset = 1,
                        Thickness = 1,
                        Transparency = 0.9,
                        CornerRadius = cornerRadius,
                        Color = Colors.White,
                        ZIndex = 100,

                        [Children] = scope:New "UIGradient" {
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 0),
                                NumberSequenceKeypoint.new(0.5, 1),
                                NumberSequenceKeypoint.new(1, 0)
                            }),
                            Rotation = 90
                        }
                    })
                }
            },
            Gradient = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = props.GradientTransparency,
                ZIndex = -40,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = cornerRadius
                    },
                    scope:New "UIGradient" {
                        Transparency = NumberSequence.new(1, 0),
                        Color = gradient,
                        Rotation = 90
                    }
                }
            },
            Shiny = scope:Computed(function(use, scope: typeof(scope))
                if not use(props.Shiny) then
                    return
                end

                return {
                    scope:ShineDecal({
                        Size = UDim2.fromScale(1, 1),
                        ImageGradient = gradient,
                        ImageTransparency = scope:Lerp(0.75, 1, props.BackgroundTransparency),
                        GradientRotation = 90,
                        ClipsDescendants = true,
                        ZIndex = -35,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = cornerRadius
                            },
                            scope:ScrollingStars({
                                Gradient = gradient,
                                ImageTransparency = props.BackgroundTransparency,
                                ZIndex = -35,

                                [Children] = scope:New "UICorner" {
                                    CornerRadius = cornerRadius
                                }
                            }),
                            scope:UIStroke({
                                BorderOffset = UDim.new(0, 3),
                                Thickness = 2,
                                Color = Colors.White,
                                Transparency = scope:Lerp(0.5, 1, props.BackgroundTransparency),
                                CornerRadius = cornerRadius,

                                [Children] = scope:New "UIGradient" {
                                    Color = gradient,
                                    Rotation = 45
                                }
                            })
                        }
                    }),
                    scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = scope:Lerp(0.85, 1, props.BackgroundTransparency),
                        ZIndex = -35,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = cornerRadius
                            },
                            scope:GradientShine({
                                Color = gradient,
                                Speed = 0.5,
                                Interval = 1,
                                Rotation = 45
                            })
                        }
                    },
                    scope:BorderGlow({
                        Size = UDim2.new(1, 104, 1, 104),
                        ImageTransparency = scope:Lerp(0.5, 1, props.BackgroundTransparency),
                        ZIndex = -2000,

                        [Children] = scope:New "UIGradient" {
                            Color = gradient,
                            Rotation = 90
                        }
                    })
                }
            end),
            scope:ShineSwipe({
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 0.9,
                Gradient = gradient,
                Lifetime = 1,
                Rotation = -90,
                CornerRadius = cornerRadius,
                ZIndex = -30
            })
        }
    })
end
