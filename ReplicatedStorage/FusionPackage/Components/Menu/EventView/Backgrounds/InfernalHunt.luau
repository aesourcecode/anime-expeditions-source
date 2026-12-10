local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local DefaultBackground = require(Package.Components.Menu.EventView.Backgrounds.Default)
local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    ScopeVector = require(Package.Components.Decals.ScopeVector),
    PointerDecal = require(Package.Components.Decals.Pointer),
    ScreenRays = require(Package.Components.Decals.ScreenRays),
    Checkered = require(Package.Components.Patterns.Checkered),
    Shine = require(Package.Components.Effects.Shine),
    Flow = require(Package.Components.Effects.Flow),
    GradientShine = require(Package.Components.Effects.GradientShine),
    DefaultBackground = require(Package.Components.Menu.EventView.Backgrounds.Default),
    SpeedLinesOverlay = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.SpeedLinesOverlay)
}

export type Properties = DefaultBackground.Properties & {
    HasShine: Fusion.UsedAs<boolean>?
}

return function(scope: Fusion.Scope, props: DefaultBackground.Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local eventStates: EventProcessor.State = props.EventStates

    -- Styling
    local intro = scope:Intro(6)
    local deviceScale = props.Scale or scope:DeviceScale()

    local gradient = eventStates.Gradient
    local brightGradient = scope:Output(Utils.overlay, gradient)
    local _primaryColor = scope:KeyOf(gradient, "Keypoints", 1, "Value")

    scope:Observer(eventStates.EventId):onChange(function()
        intro:setPosition(0)
    end)

    return scope:DefaultBackground(Utils.merge(props, {
        Gradient = gradient,
        OverlayTransparency = 0.25,

        Content = {
            props.Content,

            Gradient = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 0.5,
                ZIndex = 11,

                [Children] = scope:New "UIGradient" {
                    Color = brightGradient,
                    Transparency = NumberSequence.new(1, 0),
                    Rotation = -90
                }
            },
            -- BlackGradient = scope:New "Frame" { Size = UDim2.fromScale(1, 1),
            -- BackgroundTransparency = 0, BackgroundColor3 = Colors.Black, ZIndex = 10,

            --  [Children] = scope:New "UIGradient" { Transparency = NumberSequence.new(1,
            --  0), Rotation = 90, }, },
            scope:ScreenRays({
                Size = UDim2.fromScale(1.1, 1.1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0,

                [Keys.Parallax] = true
            }),
            scope:Checkered({
                Size = UDim2.fromScale(1, 1),
                ImageTransparency = 0.9,
                ZIndex = 20
            }),
            Vignette = scope:New "ImageLabel" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Image = Images.VignetteOverlay,
                ImageColor3 = Colors.Black,
                ZIndex = 20
            }
        }
    }))
end
