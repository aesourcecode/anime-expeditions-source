local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Image = require(Package.Components.Base.Image)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Cross = require(Package.Components.Patterns.Cross),
    GradientShine = require(Package.Components.Effects.GradientShine)
}

type Properties = Image.Properties & {}

local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    Image = "rbxassetid://137958549269697",
    ImageWidth = 24,
    ImageHeight = 24,
    ImageGradient = ColorSequence.new(Colors.WaterDark:Lerp(Colors.WaterShadow, 0.5), Colors.WaterPrimary),
    ImageTransparency = 0,
    ClipsDescendants = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local osClock = scope:OsClock(false)

    -- Styling
    local gradient = props.ImageGradient
    local _brightGradient = scope:Output(Utils.overlay, gradient)
    local primaryColor = scope:KeyOf(gradient, "Keypoints", 1, "Value")

    return scope:Frame(Utils.merge(props, {
        [Children] = {
            Water = scope:Image({
                Size = UDim2.new(1, props.ImageWidth, 0, props.ImageHeight),
                Position = scope:Computed(function(use)
                    local osClock = use(osClock)
                    local alpha = osClock % 1
                    return UDim2.fromOffset(-props.ImageWidth + alpha * props.ImageWidth, 0)
                end),
                Image = props.Image,
                ImageColor3 = primaryColor,
                ScaleType = Enum.ScaleType.Tile,
                TileSize = UDim2.fromOffset(24, 24)
            }),
            Fill = scope:Frame({
                Size = UDim2.new(1, 0, 1, -props.ImageHeight + 1),
                Position = UDim2.fromScale(0, 1),
                AnchorPoint = Vector2.yAxis,
                BackgroundTransparency = props.ImageTransparency,

                [Children] = {
                    scope:New "UIGradient" {
                        Color = gradient,
                        Rotation = 90
                    }
                }
            }),
            scope:Cross({
                Size = UDim2.new(1, 0, 1, -props.ImageHeight + 1),
                Position = UDim2.fromScale(0, 1),
                AnchorPoint = Vector2.yAxis,
                ImageColor3 = primaryColor,
                ImageTransparency = 0.75,
                ZIndex = 10
            })
            -- scope:Cross { Size = UDim2.new(1, 0, 1, -props.ImageHeight + 1), Position =
            -- UDim2.fromScale(0, 1), AnchorPoint = Vector2.yAxis, ImageTransparency =
            -- 0.5, ZIndex = 20,

            --  [Children] = scope:GradientShine { Color = brightGradient, Speed = 0.1,
            --  Interval = 0.5, Rotation = -90, } },
        }
    }))
end
