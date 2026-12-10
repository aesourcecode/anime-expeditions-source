local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local DefaultBackground = require(Package.Components.Menu.EventView.Backgrounds.Default)
local Components = {
    WindVector = require(Package.Components.Decals.WindVector),
    PointerDecal = require(Package.Components.Decals.Pointer),
    ScreenRays = require(Package.Components.Decals.ScreenRays),
    Shine = require(Package.Components.Effects.Shine),
    Flow = require(Package.Components.Effects.Flow),
    GradientShine = require(Package.Components.Effects.GradientShine),
    DefaultBackground = require(Package.Components.Menu.EventView.Backgrounds.Default),
    SpeedLinesOverlay = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.SpeedLinesOverlay),
    InkBackground = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.InkBackground)
}

return function(scope: Fusion.Scope, props: DefaultBackground.Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local eventStates = props.EventStates

    -- Styling
    local intro = scope:Intro(6)
    local _deviceScale = scope:DeviceScale()
    local viewportSize = scope:FullViewportSize()
    local mousePosition = scope:MousePosition()
    local inputPosition = scope:Spring(
        scope:Computed(function(use, scope: typeof(scope))
            local viewportSize = use(viewportSize) or Vector2.one
            local mousePosition = use(mousePosition) or Vector2.zero
            return Vector2.new(mousePosition.X / viewportSize.X - 0.5, mousePosition.Y / viewportSize.Y - 0.5)
        end),
        45
    )

    local gradient = Colors.Gradients.DragonBackground

    scope:Observer(eventStates.EventId):onChange(function()
        intro:setPosition(0)
    end)

    return scope:DefaultBackground(Utils.merge(props, {
        Gradient = gradient,
        GradientTransparency = 0,
        BackgroundTransparency = 0.75,

        Content = {
            scope:ScreenRays({
                Size = UDim2.new(1, 32, 1, 32),
                Intro = intro,
                Gradient = gradient,
                BackgroundTransparency = 0.75,
                ZIndex = 10,

                [Keys.Parallax] = true
            }),
            scope:SpeedLinesOverlay({
                ImageColor3 = gradient.Keypoints[2].Value,
                ImageTransparency = 0.85
            }),
            scope:InkBackground({
                ImageTransparency = 0.85
            })
        }
    }))
end
