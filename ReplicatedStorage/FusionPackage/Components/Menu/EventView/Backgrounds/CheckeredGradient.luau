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
    Checkered = require(Package.Components.Patterns.Checkered)
}

export type Properties = Frame.Properties & {
    EventStates: EventProcessor.State,
    Content: Fusion.Child?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    PaddingLeft: Fusion.UsedAs<UDim>?,
    Scale: Fusion.UsedAs<number>?,
    OverlayTransparency: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    PaddingLeft = UDim.new(0, 440),
    OverlayTransparency = 0
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local eventStates = props.EventStates

    -- Styling
    local intro = scope:Intro(6)
    local gradient = scope:Fallback(props.Gradient, eventStates.Gradient)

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

    scope:Observer(eventStates.EventId):onChange(function()
        intro:setPosition(0)
    end)

    return scope:Frame(Utils.merge(props, {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,

        [Children] = {
            props[Children],

            scope:Frame({
                Size = UDim2.fromScale(1, 1),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = scope:Lerp(UDim.new(), props.PaddingLeft, deviceScale)
                    },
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
            scope:New "ImageLabel" {
                Size = scope:Lerp(UDim2.fromScale(1.4, 1.4), UDim2.fromScale(1.1, 1.1), intro),
                Position = scope:Computed(function(use, scope: typeof(scope))
                    local inputPosition = use(inputPosition) or Vector2.zero
                    return UDim2.fromScale(0.5 + inputPosition.X * 0.05, 0.5 + inputPosition.Y * 0.05)
                end),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Image = scope:Fallback(eventStates.BackgroundImage, ""),
                ImageTransparency = 0,
                ScaleType = Enum.ScaleType.Crop,
                ZIndex = -90,

                [Children] = scope:New "UIGradient" {
                    Transparency = NumberSequence.new(1, 0),
                    Rotation = 90
                }
            },
            -- scope:New "Frame" { Size = UDim2.fromScale(1, 1), BackgroundColor3 =
            -- Colors.Black, ZIndex = -20,

            --  [Children] = { scope:New "UIGradient" { Transparency =
            --  NumberSequence.new(0, 1), Rotation = 90, }, }, },
            scope:Checkered({
                ImageColor3 = Colors.Black,
                ImageTransparency = 0.75,
                ZIndex = -10
            }),
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = scope:Lerp(0.15, 1, props.OverlayTransparency),
                ZIndex = -40
            },
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                ZIndex = -100
            }
        }
    }))
end
