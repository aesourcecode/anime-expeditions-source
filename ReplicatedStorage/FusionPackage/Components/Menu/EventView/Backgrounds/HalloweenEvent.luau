local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local CheckeredGradient = require(Package.Components.Menu.EventView.Backgrounds.CheckeredGradient)
local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    ScopeVector = require(Package.Components.Decals.ScopeVector),
    PointerDecal = require(Package.Components.Decals.Pointer),
    Checkered = require(Package.Components.Patterns.Checkered),
    Shine = require(Package.Components.Effects.Shine),
    Flow = require(Package.Components.Effects.Flow),
    UIParticles = require(Package.Components.UIParticles.UIParticles),
    GradientShine = require(Package.Components.Effects.GradientShine),
    BattlepassProcessor = require(Package.Components.Processors.Battlepass),
    CheckeredGradient = require(Package.Components.Menu.EventView.Backgrounds.CheckeredGradient)
}

return function(scope: Fusion.Scope, props: CheckeredGradient.Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local eventStates: EventProcessor.State = props.EventStates
    local selectedPage = scope:GetState("HalloweenEvent_SelectedPage", peek(props.Page) or "Home")

    -- Styling
    local intro = scope:Intro(6)
    local deviceScale = props.Scale or scope:DeviceScale()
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

    local battlepassStates = scope:BattlepassProcessor({
        DataKey = eventStates.EventId
    })
    local gradient = scope:Switch(selectedPage)({
        Default = eventStates.Gradient,
        Battlepass = battlepassStates.Gradient
    })

    scope:Observer(eventStates.EventId):onChange(function()
        intro:setPosition(0)
    end)

    return scope:CheckeredGradient(Utils.merge(props, {
        Gradient = gradient,

        Content = {
            scope:Shine({
                Size = UDim2.fromScale(2, 2),
                Position = UDim2.fromScale(0.5, 0.7),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Transparency = scope:Spring(
                    scope:Switch(eventStates.IsActive)({
                        [false] = 1,
                        [true] = 0.75
                    }),
                    25
                ),
                Gradient = gradient,
                ZIndex = 10,

                [Children] = scope:New "UIAspectRatioConstraint" {}
            }),
            scope:UIParticles({
                Preset = "HalloweenEvent",
                Size = UDim2.fromScale(1, 1),
                ZIndex = 15,
                SuspendWhenHidden = true,
                DestroyOnComplete = false
            })
        }
    }))
end
