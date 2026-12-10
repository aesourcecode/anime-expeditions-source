local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    ButtonBase = require(Package.Components.Base.Button),
    Stroke = require(Package.Components.Base.Stroke),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    Enabled: Fusion.UsedAs<boolean>,
    Icon: Fusion.UsedAs<string>?,
    IconSize: Fusion.UsedAs<UDim2>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    AnimatedGradient: Fusion.UsedAs<boolean>?,
    [any]: any
}

local CORNER_RADIUS = UDim.new(0, 6)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Styling states
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)

    local enabledValue = scope:Computed(function(use, scope: typeof(scope))
        return if use(props.Enabled) then 1 else 0
    end)
    local stateSpring =
        scope:Lerp(scope:Lerp(0.1, 0.5, enabledValue), scope:Lerp(0.25, 1, enabledValue), buttonStates.Spring)

    local function shine()
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.5,
            Gradient = props.Gradient,
            Lifetime = 1,
            Rotation = -90,
            ZIndex = 4,
            CornerRadius = props.CornerRadius or CORNER_RADIUS,
            Parent = button
        })
    end
    table.insert(
        scope,
        scope:Observer(props.Enabled):onChange(function()
            if peek(props.Enabled) then
                shine()
            end
        end)
    )

    return button:set(scope:ButtonBase({
        Size = props.Size or UDim2.fromOffset(56, 40),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        LayoutOrder = props.LayoutOrder,
        Active = props.Active,
        Interactable = props.Interactable,
        ZIndex = props.ZIndex,

        [OnEvent("Activated")] = props[OnEvent("Activated")],
        [Keys.Tooltip] = props[Keys.Tooltip],
        [Keys.TooltipPosition] = props[Keys.TooltipPosition],

        Content = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 0,
                BackgroundColor3 = Colors.Black,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = CORNER_RADIUS
                    },

                    Enabled = scope:Computed(function(use, scope: typeof(scope))
                        if use(props.Enabled) then
                            local intro = scope:Intro(Constants.Spring.Speed, Constants.Spring.Damping)

                            return {
                                Icon = scope:Icon_26px({
                                    Size = props.IconSize or UDim2.fromOffset(26, 26),
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    Rotation = scope:Lerp(45, 0, intro),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Icon = if props.Icon
                                        then scope:Fallback(props.Icon, "")
                                        else Images.Icons_26px.Check,
                                    ImageTransparency = 0,

                                    [Children] = {
                                        scope:New "UIScale" {
                                            Scale = scope:Lerp(1.6, 1, intro)
                                        },
                                        scope:New "UIGradient" {
                                            Color = props.Gradient,
                                            Rotation = 45
                                        }
                                    }
                                }),
                                InnerFill = scope:New "Frame" {
                                    Size = UDim2.new(1, -10, 1, -10),
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    BackgroundColor3 = Colors.White,
                                    BackgroundTransparency = scope:Lerp(0.9, 0.5, stateSpring),
                                    ZIndex = -10,

                                    [Children] = {
                                        scope:New "UICorner" {
                                            CornerRadius = CORNER_RADIUS - UDim.new(0, 3)
                                        },
                                        scope:New "UIGradient" {
                                            Color = props.Gradient,
                                            Rotation = 45
                                        }
                                    }
                                }
                            }
                        end
                    end),

                    Styling = {
                        Hovering = scope:Computed(function(use, scope: typeof(scope))
                            if use(buttonStates.Hovering) then
                                return scope:Stroke({
                                    Thickness = 2,
                                    Inset = -2,
                                    Color = Colors.White,
                                    Transparency = 0.25,
                                    CornerRadius = props.CornerRadius or CORNER_RADIUS
                                })
                            end
                        end),
                        Fill = scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundColor3 = Colors.White,
                            BackgroundTransparency = scope:Lerp(0.95, 0.75, stateSpring),
                            ZIndex = -10,

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = CORNER_RADIUS
                                },
                                scope:New "UIGradient" {
                                    Color = props.Gradient,
                                    Rotation = 45
                                }
                            }
                        },
                        scope:Stroke({
                            Thickness = 2,
                            Inset = 2,
                            Color = Colors.White,
                            Transparency = scope:Lerp(0.9, 0, stateSpring),
                            CornerRadius = CORNER_RADIUS,
                            ZIndex = -5,

                            [Children] = {
                                scope:New "UIGradient" {
                                    Color = props.Gradient,
                                    Rotation = 45
                                }
                            }
                        }),
                        scope:Stroke({
                            Thickness = 2,
                            Inset = 0,
                            Color = Colors.Black,
                            Transparency = 0,
                            CornerRadius = CORNER_RADIUS,
                            ZIndex = -5
                        })
                    }
                }
            }
        }
    }))
end
