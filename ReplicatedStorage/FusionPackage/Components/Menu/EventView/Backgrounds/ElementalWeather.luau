local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local CheckeredGradient = require(Package.Components.Menu.EventView.Backgrounds.CheckeredGradient)
local Components = {
    WindVector = require(Package.Components.Decals.WindVector),
    PointerDecal = require(Package.Components.Decals.Pointer),
    Shine = require(Package.Components.Effects.Shine),
    Flow = require(Package.Components.Effects.Flow),
    GradientShine = require(Package.Components.Effects.GradientShine),
    CheckeredGradient = require(Package.Components.Menu.EventView.Backgrounds.CheckeredGradient)
}

return function(scope: Fusion.Scope, props: CheckeredGradient.Properties)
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

    return scope:CheckeredGradient(Utils.merge(props, {
        Content = {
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
                    scope:WindVector({
                        Position = UDim2.new(0, -32, 1, -32),
                        AnchorPoint = Vector2.new(0, 1),
                        ImageColor3 = Colors.Black,
                        ImageTransparency = 0.9,
                        MirrorXAxis = true,

                        [Children] = {
                            scope:New "UIScale" {
                                Scale = deviceScale
                            },
                            scope:WindVector({
                                ImageTransparency = 0.9,
                                MirrorXAxis = true,

                                [Children] = scope:GradientShine({
                                    Color = eventStates.Gradient,
                                    Speed = 0.1,
                                    Interval = 0.5,
                                    Rotation = 0
                                })
                            })
                        }
                    }),
                    scope:WindVector({
                        Position = UDim2.new(1, 32, 1, -32),
                        AnchorPoint = Vector2.new(1, 1),
                        ImageColor3 = Colors.Black,
                        ImageTransparency = 0.9,

                        [Children] = {
                            scope:New "UIScale" {
                                Scale = deviceScale
                            },
                            scope:WindVector({
                                ImageTransparency = 0.9,

                                [Children] = scope:GradientShine({
                                    Color = eventStates.Gradient,
                                    Speed = 0.1,
                                    Interval = 0.5,
                                    Rotation = 180
                                })
                            })
                        }
                    }),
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
                    scope:WindVector({
                        Position = UDim2.new(0, -32, 0, 32),
                        AnchorPoint = Vector2.new(0, 0),
                        ImageColor3 = Colors.Black,
                        ImageTransparency = 0.9,
                        MirrorXAxis = true,
                        MirrorYAxis = true,

                        [Children] = {
                            scope:New "UIScale" {
                                Scale = deviceScale
                            },
                            scope:WindVector({
                                ImageTransparency = 0.9,
                                MirrorXAxis = true,
                                MirrorYAxis = true,

                                [Children] = scope:GradientShine({
                                    Color = eventStates.Gradient,
                                    Speed = 0.1,
                                    Interval = 0.5,
                                    Rotation = 0
                                })
                            })
                        }
                    }),
                    scope:WindVector({
                        Position = UDim2.new(1, 32, 0, 32),
                        AnchorPoint = Vector2.new(1, 0),
                        ImageColor3 = Colors.Black,
                        ImageTransparency = 0.9,
                        MirrorYAxis = true,

                        [Children] = {
                            scope:New "UIScale" {
                                Scale = deviceScale
                            },
                            scope:WindVector({
                                ImageTransparency = 0.9,
                                MirrorYAxis = true,

                                [Children] = scope:GradientShine({
                                    Color = eventStates.Gradient,
                                    Speed = 0.1,
                                    Interval = 0.5,
                                    Rotation = 180
                                })
                            })
                        }
                    }),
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
                Size = UDim2.fromScale(3, 3),
                Position = UDim2.fromScale(0.5, 0),
                AnchorPoint = Vector2.new(0.5, 0.7),
                Transparency = scope:Spring(
                    scope:Switch(eventStates.IsActive)({
                        [false] = 1,
                        [true] = 0.5
                    }),
                    25
                ),
                Gradient = eventStates.ActiveGradient,
                ZIndex = 10,

                [Children] = scope:New "UIAspectRatioConstraint" {}
            }),
            scope:Flow({
                Size = UDim2.fromScale(2, 0.75),
                Position = UDim2.fromScale(0.5, 1),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Velocity = 0.02,
                Length = 1.6,
                Transparency = 0.65,
                Gradient = eventStates.ActiveGradient
            }),
            scope:Flow({
                Size = UDim2.fromScale(2, 1.5),
                Position = UDim2.fromScale(0.5, 1),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Velocity = 0.06,
                Length = 3.2,
                Transparency = 0.85,
                Gradient = eventStates.ActiveGradient
            })
        }
    }))
end
