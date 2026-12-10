local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local ButtonStates = require(Package.State.ButtonStates)
local Components = {
    GradientShine = require(Package.Components.Effects.GradientShine),
    SparkleDecal = require(Package.Components.Decals.Sparkle)
}

type Properties = {
    ButtonStates: ButtonStates.State,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Button States
    local buttonStates = props.ButtonStates
    local pressSpring = scope:Spring(scope:Value(0), 30)

    local hoverIntro = scope:Intro(30, 0.5)
    local sparkleBounds = NumberRange.new(0.1, 0.9)
    local hoverTravel = 0.2

    return {
        scope:SparkleDecal({
            Size = scope:Lerp(UDim2.new(), UDim2.fromOffset(40, 40), scope:Lerp(hoverIntro, 1.5, pressSpring)),
            Position = scope:Lerp(
                UDim2.fromScale(sparkleBounds.Max - hoverTravel, sparkleBounds.Min + hoverTravel),
                UDim2.fromScale(sparkleBounds.Max, sparkleBounds.Min),
                scope:Lerp(hoverIntro, 1.5, pressSpring)
            ),
            Rotation = scope:Lerp(0, 5, pressSpring),
            AnchorPoint = Vector2.new(0.5, 0.5),
            ImageColor3 = Colors.Black,
            ImageTransparency = scope:Lerp(1, 0, hoverIntro),
            ZIndex = 50,

            DirectChildren = scope:SparkleDecal({
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromOffset(-2, -2),
                ImageTransparency = scope:Lerp(1, 0, hoverIntro),
                ZIndex = 60,

                [Children] = scope:New "UIGradient" {
                    Color = props.Gradient,
                    Rotation = 45
                }
            })
        }),
        scope:SparkleDecal({
            Size = scope:Lerp(UDim2.new(), UDim2.fromOffset(40, 40), scope:Lerp(hoverIntro, 1.5, pressSpring)),
            Position = scope:Lerp(
                UDim2.fromScale(sparkleBounds.Min + hoverTravel, sparkleBounds.Max - hoverTravel),
                UDim2.fromScale(sparkleBounds.Min, sparkleBounds.Max),
                scope:Lerp(hoverIntro, 1.5, pressSpring)
            ),
            Rotation = scope:Lerp(0, -5, pressSpring),
            AnchorPoint = Vector2.new(0.5, 0.5),
            ImageColor3 = Colors.Black,
            ImageTransparency = scope:Lerp(1, 0, hoverIntro),
            MirrorXAxis = true,
            MirrorYAxis = true,
            ZIndex = 50,

            DirectChildren = scope:SparkleDecal({
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromOffset(2, 2),
                ImageTransparency = scope:Lerp(1, 0, hoverIntro),
                MirrorXAxis = true,
                MirrorYAxis = true,
                ZIndex = 60,

                [Children] = scope:New "UIGradient" {
                    Color = props.Gradient,
                    Rotation = 45
                }
            })
        })
    }
end
