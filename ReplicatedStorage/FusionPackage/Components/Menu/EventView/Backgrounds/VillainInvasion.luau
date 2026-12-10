local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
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
    GradientShine = require(Package.Components.Effects.GradientShine),
    Chain = require(Package.Components.Effects.ScrollingBase.Chain),
    BattlepassProcessor = require(Package.Components.Processors.Battlepass),
    CheckeredGradient = require(Package.Components.Menu.EventView.Backgrounds.CheckeredGradient)
}

return function(scope: Fusion.Scope, props: CheckeredGradient.Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local eventStates: EventProcessor.State = props.EventStates
    local selectedPage = scope:GetState("VillainInvasion_SelectedPage", peek(props.Page) or "Home")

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
            Layer1 = scope:New "Frame" {
                Size = UDim2.fromScale(1.1, 1.1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,

                [Keys.Parallax] = true,

                [Children] = {
                    scope:New "UIScale" {
                        Scale = scope:Lerp(2, 1, intro)
                    },
                    scope:Chain({
                        Position = UDim2.fromScale(0.85, 0.75),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Rotation = 65,
                        Speed = -1,
                        Scale = deviceScale,
                        ImageGradient = gradient,
                        GradientRotation = -90
                    }),
                    scope:Chain({
                        Position = UDim2.fromScale(0.15, 0.25),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Rotation = 65,
                        Speed = -1,
                        Scale = deviceScale,
                        ImageGradient = gradient,
                        GradientRotation = -90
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
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,

                [Keys.Parallax] = true,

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
            }
        }
    }))
end
