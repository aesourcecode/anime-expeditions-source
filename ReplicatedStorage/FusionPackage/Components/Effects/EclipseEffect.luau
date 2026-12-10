local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Flow = require(Package.Components.Effects.Flow),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    DirectionalBurst = require(Package.Components.Effects.DirectionalBurst),
    SparkleBurst = require(Package.Components.Effects.SparkleBurst)
}

export type Properties = {
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(240, 240)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States

    -- Styling
    local intro = scope:Intro(4)
    local transparencyIntro = scope:Intro(8)
    local eclipseIntro = scope:Intro(6, nil, nil, scope:IsGreaterThan(intro, 0.9))
    local transparency = scope:Lerp(1, 0, transparencyIntro)
    local eclipseTransparency = scope:Lerp(1, 0, eclipseIntro)

    local gradient = Colors.Gradients.EclipseOrange

    return scope:Frame(Utils.merge(props, {
        [Children] = {
            scope:Shine({
                Size = UDim2.fromScale(200 / 240, 200 / 240),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Color = Colors.EclipseOrange,
                Transparency = eclipseTransparency,
                ZIndex = -110
            }),
            scope:Shine({
                Size = UDim2.fromScale(200 / 240, 200 / 240),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Color = Colors.EclipseOrange,
                Transparency = eclipseTransparency,
                ZIndex = -110
            }),
            scope:Shine({
                Size = UDim2.fromScale(360 / 240, 360 / 240),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Color = Colors.EclipseOrange,
                Transparency = eclipseTransparency,
                ZIndex = -110
            }),

            Glow = scope:Image({
                Size = UDim2.fromScale(1, 1),
                Image = "rbxassetid://88636337167778",
                ImageTransparency = transparency,
                ZIndex = -100
            }),

            Fill = scope:Frame({
                Size = UDim2.fromScale(100 / 240, 100 / 240),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = Colors.EclipseBright,
                BackgroundTransparency = transparency,
                ZIndex = -90,

                [Children] = scope:New "UICorner" {
                    CornerRadius = UDim.new(1, 0)
                }
            }),

            Offset = scope:Frame({
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 1),
                AnchorPoint = Vector2.new(0.5, 0),
                Rotation = scope:Lerp(-45, 0, intro),
                ZIndex = -80,

                [Children] = {
                    scope:Frame({
                        Size = UDim2.fromScale(1, 2),
                        Position = UDim2.fromScale(0.5, 1),
                        AnchorPoint = Vector2.new(0.5, 1),

                        [Children] = {
                            scope:Frame({
                                Size = UDim2.fromScale(1, 1 / 2),

                                [Children] = {
                                    scope:Image({
                                        Size = UDim2.fromScale(1, 1),
                                        Image = "rbxassetid://88636337167778",
                                        ImageTransparency = eclipseTransparency,
                                        ZIndex = -90
                                    }),
                                    Fill = scope:Frame({
                                        Size = UDim2.fromScale(100 / 240, 100 / 240),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        BackgroundColor3 = Colors.Black,
                                        BackgroundTransparency = transparency,
                                        ZIndex = -80,

                                        [Children] = scope:New "UICorner" {
                                            CornerRadius = UDim.new(1, 0)
                                        }
                                    }),
                                    Glow = scope:Image({
                                        Size = UDim2.fromScale(1, 1),
                                        Image = "rbxassetid://88636337167778",
                                        ImageTransparency = eclipseTransparency,
                                        ZIndex = -100
                                    })
                                }
                            })
                        }
                    })
                }
            }),

            Sparkle = scope:Frame({
                Size = UDim2.fromScale(160 / 240, 160 / 240),
                Position = UDim2.fromScale(84 / 240, 16 / 240),
                AnchorPoint = Vector2.new(0, 0),
                Image = "rbxassetid://106820131185275",
                ImageTransparency = eclipseTransparency,
                ZIndex = -70,

                [Children] = scope:Image({
                    Size = UDim2.fromScale(1, 1),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Image = "rbxassetid://106820131185275",
                    ImageTransparency = eclipseTransparency,

                    [Children] = {
                        scope:New "UIScale" {
                            Scale = eclipseIntro
                        }
                    }
                })
            })
        }
    }))
end
