local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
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
        [4] = {
            Size = UDim2.fromScale(2053 / 1920, 1120 / 1080),
            Position = UDim2.fromScale(-680 / 1920, -192 / 1080)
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
        [9] = {
            Size = UDim2.fromScale(2154 / 1920, 1175 / 1080),
            Position = UDim2.fromScale(760 / 1920, 65 / 1080)
        },
        [10] = {
            Size = UDim2.fromScale(2053 / 1920, 1120 / 1080),
            Position = UDim2.fromScale(180 / 1920, -192 / 1080)
        },
        [11] = {
            Size = UDim2.fromScale(1178 / 1920, 970 / 1080),
            Position = UDim2.fromScale(-180 / 1920, 210 / 1080)
        },
        [12] = {
            Size = UDim2.fromScale(1492 / 1920, 814 / 1080),
            Position = UDim2.fromScale(317 / 1920, 381 / 1080)
        }
    }
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Styling
    local gradient = props.Gradient
        or ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(136, 0, 255)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(19, 0, 81)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(35, 0, 150))
        })
    local _brightGradient = scope:Output(Utils.overlay, gradient)

    return scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = props.ZIndex,

        [Children] = {
            Clouds = scope:New "Frame" {
                Size = UDim2.fromScale(2.5, 2.5),
                Position = UDim2.fromScale(0.5, 0.5),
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
                                ImageTransparency = props.ImageTransparency,
                                ScaleType = Enum.ScaleType.Fit,

                                [Children] = {
                                    scope:New "UIGradient" {
                                        Color = gradient,
                                        Rotation = 90
                                    }
                                }
                            }
                    end
                )
            }
        }
    }
end
