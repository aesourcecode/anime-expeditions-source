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
    UICorner = require(Package.Components.Base.UICorner),
    Wind = require(Package.Components.Decals.Wind),
    Checkered = require(Package.Components.Patterns.Checkered)
}

type Properties = StyledBlock.Properties & {
    Gradient: Fusion.UsedAs<ColorSequence>?,
    HasDecal: boolean?,
    Intro: Fusion.UsedAs<number>?,
    [any]: any
}
local DefaultProperties = {
    BackgroundColor3 = Colors.Black,
    BackgroundTransparency = 0,
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local hasGradient = scope:IsValid(props.Gradient)
    local isFlipped = math.random() < 0.5
    local intro = props.Intro or scope:Intro(12)

    return {
        Fill = scope:New "Frame" {
            Size = scope:Lerp(UDim2.fromScale(0.75, 1), UDim2.fromScale(1, 1), intro),
            Position = UDim2.fromScale(0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0),
            BackgroundColor3 = props.BackgroundColor3,
            BackgroundTransparency = props.BackgroundTransparency,

            [Children] = {
                scope:UICorner(props),

                Pattern = scope:Checkered({
                    Size = UDim2.fromScale(1, 1),
                    ImageColor3 = Colors.White,
                    ImageTransparency = scope:Lerp(
                        scope:Switch(hasGradient)({
                            [false] = 0.9,
                            [true] = 0.8
                        }),
                        1,
                        props.BackgroundTransparency
                    ),
                    ZIndex = 5,

                    [Children] = {
                        scope:UICorner(props),

                        scope:New "UIGradient" {
                            Color = props.Gradient,
                            Transparency = NumberSequence.new(1, 0),
                            Rotation = 90
                        }
                    }
                }),
                Decal = scope:Computed(function(use, scope: typeof(scope))
                    if use(props.HasDecal) ~= false then
                        return {
                            scope:Wind({
                                Position = UDim2.fromScale(0, 1),
                                AnchorPoint = Vector2.new(0.25, 0.5),
                                MirrorXAxis = true,
                                ZIndex = 50,

                                [Children] = scope:New "UIGradient" {
                                    Color = props.Gradient
                                }
                            }),
                            scope:Wind({
                                Position = UDim2.fromScale(1, 1),
                                AnchorPoint = Vector2.new(0.75, 0.5),
                                ZIndex = 50,

                                [Children] = scope:New "UIGradient" {
                                    Color = props.Gradient,
                                    Rotation = 180
                                }
                            })
                        }
                    end
                end),
                scope:Stroke({
                    Thickness = 4,
                    Inset = 4,
                    Transparency = props.BackgroundTransparency,
                    Color = props.BackgroundColor3,
                    CornerRadius = props.CornerRadius,
                    BottomLeftRadius = props.BottomLeftRadius,
                    BottomRightRadius = props.BottomRightRadius,
                    TopLeftRadius = props.TopLeftRadius,
                    TopRightRadius = props.TopRightRadius,
                    ZIndex = 10,

                    [Children] = {
                        scope:New "UIGradient" {}
                    }
                }),
                scope:Stroke({
                    Thickness = 2,
                    Color = Colors.White,
                    Transparency = scope:Switch(hasGradient)({
                        [false] = 0.85,
                        [true] = 0.7
                    }),
                    CornerRadius = props.CornerRadius,
                    BottomLeftRadius = props.BottomLeftRadius,
                    BottomRightRadius = props.BottomRightRadius,
                    TopLeftRadius = props.TopLeftRadius,
                    TopRightRadius = props.TopRightRadius,
                    ZIndex = 10,

                    [Children] = {
                        scope:New "UIGradient" {
                            Color = props.Gradient
                        }
                    }
                })
            }
        }
    }
end
