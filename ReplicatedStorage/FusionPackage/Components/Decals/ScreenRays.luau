local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Frame = require(Package.Components.Base.Frame)
local Components = {
    Frame = require(Package.Components.Base.Frame)
}

type Properties = Frame.Properties & {
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Intro: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundColor3 = Colors.White,
    BackgroundTransparency = 0.5
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- Styling
    local intro = props.Intro or scope:Intro(16)
    local _transparency = scope:Lerp(1, 0, intro)
    local gradient = props.Gradient

    return scope:Frame(Utils.merge(props, {
        BackgroundTransparency = 1,

        [Children] = {
            props[Children],

            Layer1 = scope:Frame({
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),

                [Children] = {
                    scope:New "UIScale" {
                        Scale = scope:Lerp(4, 1, intro)
                    },
                    scope:Frame({
                        Size = UDim2.new(0.35, 0, 5, 0),
                        Rotation = 45,
                        Position = UDim2.fromScale(0.05, 0),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = scope:Lerp(1, props.BackgroundTransparency, intro),
                        BackgroundColor3 = props.BackgroundColor3,
                        ZIndex = -10,

                        [Children] = scope:New "UIGradient" {
                            Transparency = NumberSequence.new(1, 0),
                            Color = gradient,
                            Rotation = 90
                        }
                    }),
                    scope:Frame({
                        Size = UDim2.new(0.35, 0, 5, 0),
                        Rotation = -45,
                        Position = UDim2.fromScale(0.95, 0),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = scope:Lerp(1, props.BackgroundTransparency, intro),
                        BackgroundColor3 = props.BackgroundColor3,
                        ZIndex = -10,

                        [Children] = scope:New "UIGradient" {
                            Transparency = NumberSequence.new(1, 0),
                            Color = gradient,
                            Rotation = 90
                        }
                    })
                }
            }),
            Layer2 = scope:Frame({
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),

                [Children] = {
                    scope:New "UIScale" {
                        Scale = scope:Lerp(2, 1, intro)
                    },
                    scope:Frame({
                        Size = UDim2.new(0.35, 0, 5, 0),
                        Rotation = 30,
                        Position = UDim2.fromScale(0.2, 0),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = scope:Lerp(1, props.BackgroundTransparency, intro),
                        BackgroundColor3 = props.BackgroundColor3,
                        ZIndex = -10,

                        [Children] = scope:New "UIGradient" {
                            Transparency = NumberSequence.new(1, 0),
                            Color = gradient,
                            Rotation = 90
                        }
                    }),
                    scope:Frame({
                        Size = UDim2.new(0.35, 0, 5, 0),
                        Rotation = -30,
                        Position = UDim2.fromScale(0.8, 0),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = scope:Lerp(1, props.BackgroundTransparency, intro),
                        BackgroundColor3 = props.BackgroundColor3,
                        ZIndex = -10,

                        [Children] = scope:New "UIGradient" {
                            Transparency = NumberSequence.new(1, 0),
                            Color = gradient,
                            Rotation = 90
                        }
                    })
                }
            })
        }
    }))
end
