local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    WheelDesign = require(Package.Components.Decals.WheelDesign)
}

type Properties = {
    BackgroundTransparency: Fusion.UsedAs<number>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    HasDecal: boolean?,
    [any]: any
}
local DefaultProperties = {
    BackgroundTransparency = 0,
    BackgroundColor3 = Colors.Black
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local hasGradient = scope:IsValid(props.Gradient)

    return {
        scope:New "Frame" {
            Size = UDim2.new(1, 120, 1, 0),
            Position = UDim2.fromScale(0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0),
            BackgroundColor3 = props.BackgroundColor3,
            BackgroundTransparency = scope:Lerp(0.25, 1, props.BackgroundTransparency),

            [Children] = {
                scope:New "UIGradient" {
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1),
                        NumberSequenceKeypoint.new(0.2, 0),
                        NumberSequenceKeypoint.new(0.8, 0),
                        NumberSequenceKeypoint.new(1, 1)
                    })
                },
                scope:Stroke({
                    Thickness = 2,
                    Color = Colors.White,
                    Transparency = scope:Switch(hasGradient)({
                        [false] = scope:Lerp(0.85, 1, props.BackgroundTransparency),
                        [true] = scope:Lerp(0.75, 1, props.BackgroundTransparency)
                    }),
                    ZIndex = 10,

                    [Children] = scope:New "UIGradient" {
                        Color = props.Gradient,
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 1),
                            NumberSequenceKeypoint.new(0.2, 0),
                            NumberSequenceKeypoint.new(0.8, 0),
                            NumberSequenceKeypoint.new(1, 1)
                        })
                    }
                }),
                scope:Stroke({
                    Thickness = 3,
                    Inset = 5,
                    Color = Colors.White,
                    Transparency = scope:Switch(hasGradient)({
                        [false] = 0.95,
                        [true] = 0.9
                    }),
                    ZIndex = 10,

                    [Children] = scope:New "UIGradient" {
                        Color = props.Gradient,
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 1),
                            NumberSequenceKeypoint.new(0.2, 0),
                            NumberSequenceKeypoint.new(0.8, 0),
                            NumberSequenceKeypoint.new(1, 1)
                        })
                    }
                })
            }
        }
    }
end
