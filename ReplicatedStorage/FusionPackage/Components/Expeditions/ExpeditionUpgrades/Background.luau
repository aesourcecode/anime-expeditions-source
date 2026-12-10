local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    Sizeless = require(Package.Components.Base.Sizeless),
    ScrollingStars = require(Package.Components.Effects.ScrollingStars),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    Gradient: Fusion.UsedAs<ColorSequence>,
    [any]: any
}

local Parameters = {
    Clouds = {
        [1] = {
            Size = UDim2.fromScale(1492 / 1920, 814 / 1080),
            Position = UDim2.fromScale(-117 / 1920, -274 / 1080)
        },
        [2] = {
            Size = UDim2.fromScale(1492 / 1920, 814 / 1080),
            Position = UDim2.fromScale(416 / 1920, -274 / 1080)
        },
        [3] = {
            Size = UDim2.fromScale(1492 / 1920, 814 / 1080),
            Position = UDim2.fromScale(696 / 1920, 481 / 1080)
        },
        [5] = {
            Size = UDim2.fromScale(1178 / 1920, 970 / 1080),
            Position = UDim2.fromScale(-117 / 1920, -274 / 1080)
        },
        [6] = {
            Size = UDim2.fromScale(1178 / 1920, 970 / 1080),
            Position = UDim2.fromScale(180 / 1920, 110 / 1080)
        },
        [7] = {
            Size = UDim2.fromScale(2154 / 1920, 1175 / 1080),
            Position = UDim2.fromScale(-417 / 1920, 386 / 1080)
        },
        [8] = {
            Size = UDim2.fromScale(2154 / 1920, 1175 / 1080),
            Position = UDim2.fromScale(831 / 1920, -247 / 1080)
        },
        [10] = {
            Size = UDim2.fromScale(2053 / 1920, 1120 / 1080),
            Position = UDim2.fromScale(180 / 1920, -192 / 1080)
        },
        [11] = {
            Size = UDim2.fromScale(1178 / 1920, 970 / 1080),
            Position = UDim2.fromScale(-180 / 1920, 210 / 1080)
        }
    }
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local component = scope:Value()
    local inputPosition = scope:InputPosition(component)

    return component:set(scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 0,
        BackgroundColor3 = Colors.Black,
        ZIndex = props.ZIndex,

        [Children] = {
            Gradient = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 0.75,
                ZIndex = -100,

                [Children] = {
                    scope:New "UIGradient" {
                        Color = props.Gradient,
                        Rotation = 90
                    }
                }
            },
            Clouds = scope:New "Frame" {
                Size = UDim2.fromScale(2.5, 2.5),
                Position = scope:Spring(
                    scope:Computed(function(use, scope: typeof(scope))
                        local scaledPosition = use(inputPosition)
                        local offset = scaledPosition - Vector2.new(0.5, 0.5)
                        return UDim2.fromScale(0.25 + offset.X * 0.025, 0.5 + offset.Y * 0.025)
                    end),
                    15
                ),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                ZIndex = -5,

                [Children] = scope:ForPairs(
                    Parameters.Clouds,
                    function(use, scope: typeof(scope), index: number, parameters)
                        local imageIndex = (index - 1) % 3 + 1
                        return index,
                            scope:New "ImageLabel" {
                                Size = parameters.Size,
                                Position = parameters.Position,
                                BackgroundTransparency = 1,
                                Image = Images.StarBackground.Clouds[imageIndex].AssetId,
                                ImageTransparency = 0.85,
                                ScaleType = Enum.ScaleType.Fit,

                                [Children] = {
                                    scope:New "UIGradient" {
                                        Color = props.Gradient,
                                        Rotation = 90
                                    }
                                }
                            }
                    end
                )
            },

            StarLayer1 = scope:ScrollingStars({
                Size = UDim2.fromScale(2, 2),
                Position = scope:Spring(
                    scope:Computed(function(use, scope: typeof(scope))
                        local scaledPosition = use(inputPosition)
                        local offset = scaledPosition - Vector2.new(0.5, 0.5)
                        return UDim2.fromScale(0.5 + offset.X * 0.05, 0.5 + offset.Y * 0.05)
                    end),
                    15
                ),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Speed = 0.005,
                Gradient = props.Gradient,
                ImageTransparency = 0.75,
                ZIndex = -10,

                [Children] = {
                    scope:New "UIScale" {
                        Scale = 0.75
                    }
                }
            }),
            StarLayer3 = scope:ScrollingStars({
                Size = UDim2.fromScale(2, 2),
                Position = scope:Spring(
                    scope:Computed(function(use, scope: typeof(scope))
                        local scaledPosition = use(inputPosition)
                        local offset = scaledPosition - Vector2.new(0.5, 0.5)
                        return UDim2.fromScale(0.5 + offset.X * 0.1, 0.5 + offset.Y * 0.1)
                    end),
                    15
                ),
                Speed = 0.005,
                Gradient = props.Gradient,
                ImageTransparency = 0.75,
                ZIndex = -10
            })
        }
    })
end
