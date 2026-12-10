local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    Frame = require(Package.Components.Base.Frame)
}

export type Properties = {
    EventStates: EventProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    GradientTransparency: Fusion.UsedAs<number>?,
    BackgroundTransparency: Fusion.UsedAs<number>?,
    IsEventView: Fusion.UsedAs<boolean>?,
    [any]: any
}
local DefaultProperties = {
    BackgroundTransparency = 0.5,
    GradientTransparency = 0.75,
    CornerRadius = UDim.new(0, 8),
    IsEventView = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local eventStates = props.EventStates

    -- Styling
    local intro = scope:Intro(6)
    local gradient = scope:Fallback(props.Gradient, eventStates.Gradient)
    local disabledTransparency = scope:Lerp(props.BackgroundTransparency, 1, 0.5)

    local deviceScale = scope:DeviceScale()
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
    local leftInsetPadding = scope:InsetPadding("Left", UDim.new(0, 8))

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
                    local isEventView = use(props.IsEventView)
                    if not isEventView then
                        return UDim2.fromScale(1, 1)
                    end

                    local deviceScale = use(deviceScale) or 1
                    local leftInsetPadding = use(leftInsetPadding) or UDim.new()
                    return UDim2.new(1, -440 * deviceScale - leftInsetPadding.Offset, 1, 0)
                end),
                Position = UDim2.fromScale(1, 0),
                AnchorPoint = Vector2.xAxis,
                ZIndex = 100,

                [Children] = {
                    props.Content
                }
            }),

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = props.GradientTransparency,
                ZIndex = 10,

                [Children] = {
                    scope:New "UIGradient" {
                        Color = gradient,
                        Transparency = NumberSequence.new(1, 0),
                        Rotation = 90
                    }
                }
            },
            scope:New "ImageLabel" {
                Size = UDim2.fromScale(1.05, 1.05),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Image = scope:Fallback(eventStates.BackgroundImage, ""),
                ImageTransparency = scope:Spring(
                    scope:Switch(eventStates.IsActive)({
                        [false] = disabledTransparency,
                        [true] = props.BackgroundTransparency
                    }),
                    25
                ),
                ScaleType = Enum.ScaleType.Crop,

                [Keys.Parallax] = true,

                [Children] = scope:New "UIGradient" {
                    Transparency = NumberSequence.new(1, 0),
                    Rotation = 90
                }
            },
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                ZIndex = -10
            }
        }
    }))
end
