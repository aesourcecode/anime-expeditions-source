local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local NoiseGradient = require(Package.Components.Menu.EventView.Backgrounds.NoiseGradient)
local Components = {
    ScopeVector = require(Package.Components.Decals.ScopeVector),
    PointerDecal = require(Package.Components.Decals.Pointer),
    Checkered = require(Package.Components.Patterns.Checkered),
    Shine = require(Package.Components.Effects.Shine),
    Flow = require(Package.Components.Effects.Flow),
    GradientShine = require(Package.Components.Effects.GradientShine),
    NoiseGradient = require(Package.Components.Menu.EventView.Backgrounds.NoiseGradient)
}

return function(scope: Fusion.Scope, props: NoiseGradient.Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local eventStates = props.EventStates

    -- Styling
    local intro = scope:Intro(6)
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

    scope:Observer(eventStates.EventId):onChange(function()
        intro:setPosition(0)
    end)

    return scope:NoiseGradient(Utils.merge(props, {
        Content = {
            scope:New "Frame" {
                Size = scope:Computed(function(use, scope: typeof(scope))
                    local deviceScale = use(deviceScale) or 1
                    return UDim2.new(1, 0, 0, 160 * deviceScale)
                end),
                BackgroundTransparency = 0.5,

                [Children] = {
                    scope:New "UIGradient" {
                        Color = eventStates.Gradient,
                        Transparency = NumberSequence.new(1, 0)
                    },
                    scope:Checkered({
                        ImageTransparency = 0.9,
                        ImageColor3 = Colors.Black
                    })
                }
            },
            -- scope:New "Frame" { Size = UDim2.fromScale(1, 1), BackgroundTransparency =
            -- 0, BackgroundColor3 = Colors.Black,

            --  [Children] = { scope:New "UIGradient" { Transparency =
            --  NumberSequence.new(1, 0), Rotation = 90, }, }, },
            Layer1 = scope:New "Frame" {
                Size = UDim2.fromScale(1.1, 1.1),
                Position = scope:Computed(function(use, scope: typeof(scope))
                    local inputPosition = use(inputPosition) or Vector2.zero
                    return UDim2.fromScale(0.5 + inputPosition.X * 0.05, 0.5 + inputPosition.Y * 0.05)
                end),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,

                [Children] = {
                    scope:New "UIScale" {
                        Scale = scope:Lerp(2, 1, intro)
                    },
                    scope:New "Frame" {
                        Size = UDim2.new(0, 640, 5, 0),
                        Rotation = 45,
                        Position = UDim2.fromScale(-0.05, 0),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 0.8,
                        BackgroundColor3 = Colors.Black,
                        ZIndex = -10,

                        [Children] = {
                            scope:New "UIScale" {
                                Scale = deviceScale
                            },
                            scope:New "UIGradient" {
                                Transparency = NumberSequence.new(1, 0),
                                Rotation = 90
                            }
                        }
                    },
                    scope:New "Frame" {
                        Size = UDim2.new(0, 640, 5, 0),
                        Rotation = -45,
                        Position = UDim2.fromScale(1.05, 0),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 0.8,
                        BackgroundColor3 = Colors.Black,
                        ZIndex = -10,

                        [Children] = {
                            scope:New "UIScale" {
                                Scale = deviceScale
                            },
                            scope:New "UIGradient" {
                                Transparency = NumberSequence.new(1, 0),
                                Rotation = 90
                            }
                        }
                    }
                }
            },
            Layer2 = scope:New "Frame" {
                Size = UDim2.fromScale(1.05, 1.05),
                Position = scope:Computed(function(use, scope: typeof(scope))
                    local inputPosition = use(inputPosition) or Vector2.zero
                    return UDim2.fromScale(0.5 + inputPosition.X * 0.025, 0.5 + inputPosition.Y * 0.025)
                end),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,

                [Children] = {
                    scope:New "UIScale" {
                        Scale = scope:Lerp(1.5, 1, intro)
                    },
                    scope:New "Frame" {
                        Size = UDim2.new(0, 640, 5, 0),
                        Rotation = 30,
                        Position = UDim2.fromScale(0.05, 0),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 0.8,
                        BackgroundColor3 = Colors.Black,
                        ZIndex = -10,

                        [Children] = {
                            scope:New "UIScale" {
                                Scale = deviceScale
                            },
                            scope:New "UIGradient" {
                                Transparency = NumberSequence.new(1, 0),
                                Rotation = 90
                            }
                        }
                    },
                    scope:New "Frame" {
                        Size = UDim2.new(0, 640, 5, 0),
                        Rotation = -30,
                        Position = UDim2.fromScale(0.95, 0),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 0.8,
                        BackgroundColor3 = Colors.Black,
                        ZIndex = -10,

                        [Children] = {
                            scope:New "UIScale" {
                                Scale = deviceScale
                            },
                            scope:New "UIGradient" {
                                Transparency = NumberSequence.new(1, 0),
                                Rotation = 90
                            }
                        }
                    }
                }
            },
            scope:Shine({
                Size = UDim2.fromScale(1.5, 2.5),
                Position = UDim2.fromScale(0.3, 1),
                AnchorPoint = Vector2.new(0.5, 0.4),
                Transparency = scope:Spring(
                    scope:Switch(eventStates.IsActive)({
                        [false] = 1,
                        [true] = 0.5
                    }),
                    25
                ),
                Gradient = scope:Output(Utils.overlay, eventStates.ActiveGradient),
                ZIndex = 10
            })
        }
    }))
end
