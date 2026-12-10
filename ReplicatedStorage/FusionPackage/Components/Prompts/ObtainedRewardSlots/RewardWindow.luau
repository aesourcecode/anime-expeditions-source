local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = StyledBlock.Properties & {
    IntroSize: Fusion.UsedAs<UDim2>?,
    Alpha: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    IntroSize = UDim2.new(1, 160, 1, 48),
    AutomaticSize = Enum.AutomaticSize.Y,
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Left,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 12),
    Wraps = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- Styling
    local intro = scope:Intro(12)
    local alpha = props.Alpha or intro

    return scope:StyledBlock(Utils.merge(props, {
        Styling = {
            props.Styling,

            scope:New "Frame" {
                Size = scope:Lerp(props.IntroSize, UDim2.fromScale(1, 1), alpha),
                Position = UDim2.fromScale(0.5, 0.5),
                Rotation = scope:Lerp(-5, 0, intro),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = scope:Lerp(1, 0.5, alpha),
                BackgroundColor3 = Colors.Black,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = UDim.new(0, 12)
                    },
                    scope:Stroke({
                        Thickness = 3,
                        Inset = 3,
                        Transparency = scope:Lerp(1, 0.5, alpha),
                        CornerRadius = UDim.new(0, 12)
                    }),
                    scope:Stroke({
                        Thickness = 3,
                        Inset = scope:Lerp(-24, 0, intro),
                        Transparency = scope:Lerp(0, 1, intro),
                        Color = Colors.White,
                        CornerRadius = UDim.new(0, 12),

                        [Children] = scope:New "UIGradient" {
                            Color = Colors.Gradients.Yen
                        }
                    }),
                    scope:Stroke({
                        Thickness = 3,
                        Rotation = scope:Lerp(-4, 0, intro),
                        Inset = scope:Lerp(-36, 0, intro),
                        Transparency = scope:Lerp(0.5, 1, intro),
                        Color = Colors.White,
                        CornerRadius = UDim.new(0, 12),

                        [Children] = scope:New "UIGradient" {
                            Color = Colors.Gradients.Yen
                        }
                    }),
                    scope:Stroke({
                        Thickness = 3,
                        Rotation = scope:Lerp(-8, 0, intro),
                        Inset = scope:Lerp(-48, 0, intro),
                        Transparency = scope:Lerp(0.75, 1, intro),
                        Color = Colors.White,
                        CornerRadius = UDim.new(0, 12),

                        [Children] = scope:New "UIGradient" {
                            Color = Colors.Gradients.Yen
                        }
                    }),
                    scope:ShineSwipe({
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 0.5,
                        Gradient = Colors.Gradients.Yen,
                        Rotation = -90,
                        Lifetime = 1,
                        CornerRadius = UDim.new(0, 12),
                        ZIndex = -10
                    })
                }
            }
        }
    }))
end
