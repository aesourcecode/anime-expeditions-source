local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    Chain = require(Package.Components.Effects.ScrollingBase.Chain)
}

type Properties = {
    EventStates: EventProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Intro: Fusion.UsedAs<number>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local eventStates = props.EventStates

    -- Styling
    local intro = props.Intro or scope:Intro(6)
    local gradient = scope:Fallback(props.Gradient, eventStates.Gradient)

    return {
        scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,

            [Children] = {
                scope:New "UIScale" {
                    Scale = scope:Lerp(1.25, 1, intro)
                },
                Chains = scope:New "Frame" {
                    Size = UDim2.fromScale(1.05, 1.05),
                    BackgroundTransparency = 1,

                    [Keys.Parallax] = true,

                    [Children] = {
                        scope:Chain({
                            Position = UDim2.fromScale(0.85, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Rotation = 25,
                            Speed = -1,
                            ImageGradient = gradient,
                            GradientRotation = -90
                        }),
                        scope:Chain({
                            Position = UDim2.fromScale(0.15, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Rotation = -25,
                            Speed = -1,
                            ImageGradient = gradient,
                            GradientRotation = -90
                        })
                    }
                }
            }
        },
        scope:Shine({
            Size = UDim2.fromScale(2.5, 2.5),
            Position = UDim2.fromScale(0.5, 1),
            AnchorPoint = Vector2.new(0.5, 0.3),
            Transparency = scope:Spring(
                scope:Switch(eventStates.IsActive)({
                    [false] = 1,
                    [true] = 0.25
                }),
                25
            ),
            Gradient = gradient,

            [Children] = scope:New "UIAspectRatioConstraint" {}
        }),
        scope:DirectionalSpecks({
            Gradient = scope:Output(Utils.overlay, gradient),
            Direction = -Vector2.yAxis,
            Transparency = scope:Spring(
                scope:Switch(eventStates.IsActive)({
                    [false] = 1,
                    [true] = 0
                }),
                25
            ),
            Count = 24,
            ClipsDescendants = true
        })
    }
end
