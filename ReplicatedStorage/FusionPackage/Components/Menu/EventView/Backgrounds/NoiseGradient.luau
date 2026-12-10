local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local Frame = require(Package.Components.Base.Frame)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Noise = require(Package.Components.Patterns.Noise)
}

export type Properties = Frame.Properties & {
    EventStates: EventProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local eventStates = props.EventStates

    -- Styling
    local intro = scope:Intro(6)
    local deviceScale = scope:DeviceScale()
    local gradient = scope:Fallback(props.Gradient, eventStates.Gradient)

    scope:Observer(eventStates.EventId):onChange(function()
        intro:setPosition(0)
    end)

    return scope:Frame(Utils.merge(props, {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,

        [Children] = {
            props[Children],

            scope:Frame({
                Size = scope:Computed(function(use, scope: typeof(scope))
                    local deviceScale = use(deviceScale) or 1
                    return UDim2.new(1, -400 * deviceScale, 1, 0)
                end),
                Position = UDim2.fromScale(1, 0),
                AnchorPoint = Vector2.xAxis,

                [Children] = {
                    props.Content
                }
            }),

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 0.75,
                ZIndex = -10,

                [Children] = {
                    scope:New "UIGradient" {
                        Color = gradient,
                        Transparency = NumberSequence.new(0.5, 0),
                        Rotation = 90
                    }
                }
            },
            -- scope:New "Frame" { Size = UDim2.fromScale(1, 1), BackgroundColor3 =
            -- Colors.Black, ZIndex = -20,

            --  [Children] = { scope:New "UIGradient" { Transparency =
            --  NumberSequence.new(0, 1), Rotation = 90, }, }, },
            scope:Noise({
                ImageTransparency = 0.9,
                ZIndex = -30
            }),
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                ZIndex = -40
            }
        }
    }))
end
