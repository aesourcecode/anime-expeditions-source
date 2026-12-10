local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local CheckeredGradient = require(Package.Components.Menu.EventView.Backgrounds.CheckeredGradient)
local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    ScopeVector = require(Package.Components.Decals.ScopeVector),
    PointerDecal = require(Package.Components.Decals.Pointer),
    ScreenRays = require(Package.Components.Decals.ScreenRays),
    Checkered = require(Package.Components.Patterns.Checkered),
    Shine = require(Package.Components.Effects.Shine),
    Flow = require(Package.Components.Effects.Flow),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingStars = require(Package.Components.Effects.ScrollingStars),
    BattlepassProcessor = require(Package.Components.Processors.Battlepass),
    CheckeredGradient = require(Package.Components.Menu.EventView.Backgrounds.CheckeredGradient),
    SpeedLinesOverlay = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.SpeedLinesOverlay)
}

export type Properties = CheckeredGradient.Properties & {
    HasShine: Fusion.UsedAs<boolean>?
}

return function(scope: Fusion.Scope, props: CheckeredGradient.Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local eventStates: EventProcessor.State = props.EventStates

    -- Styling
    local intro = scope:Intro(6)
    local deviceScale = props.Scale or scope:DeviceScale()

    local gradient = eventStates.Gradient
    local _primaryColor = scope:KeyOf(gradient, "Keypoints", 1, "Value")

    scope:Observer(eventStates.EventId):onChange(function()
        intro:setPosition(0)
    end)

    return scope:CheckeredGradient(Utils.merge(props, {
        Gradient = gradient,
        OverlayTransparency = 0.25,

        Content = {
            props.Content,

            scope:ScreenRays({
                Name = "ScreenRays",
                Size = UDim2.new(1, 32, 1, 32),
                Intro = intro,
                Gradient = gradient,
                BackgroundTransparency = 0.9,
                ZIndex = 10,

                [Keys.Parallax] = true
            }),
            scope:ScrollingStars({
                Gradient = gradient,
                ImageTransparency = 0.5,
                StepTime = 1 / 45,
                Speed = 0.05
            }),
            Shine = scope:Computed(function(use, scope: typeof(scope))
                if use(props.HasShine) == false then
                    return
                end

                return scope:Shine({
                    Size = UDim2.fromScale(2, 2),
                    Position = UDim2.fromScale(0.5, 0.7),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Transparency = scope:Spring(
                        scope:Switch(eventStates.IsActive)({
                            [false] = 1,
                            [true] = 0.5
                        }),
                        25
                    ),
                    Gradient = gradient,
                    ZIndex = 10,

                    [Children] = scope:New "UIAspectRatioConstraint" {}
                })
            end)
        }
    }))
end
