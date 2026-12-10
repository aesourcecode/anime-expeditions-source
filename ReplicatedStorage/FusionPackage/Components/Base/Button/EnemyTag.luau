local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    ButtonBase = require(Package.Components.ButtonBase),
    Stroke = require(Package.Components.Base.Stroke),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    Type: Fusion.UsedAs<string>,
    Selected: Fusion.UsedAs<boolean>,
    ScrollingGradient: false?,
    [any]: any
}

local CORNER_RADIUS = UDim.new(0, 8)
local DESCRIPTIONS = {
    Flying = "Only targetable by Air/Hybrid units",
    Tank = "Increased health, but slightly decreased movement speed",
    Resistant = "-50% DoT Damage",
    Sprinter = "Increased movement speed, but decreased health",
    Clone = "Spawns basic enemies on death",
    Spawner = "Periodically spawns basic enemies",
    Teleports = "Teleports between paths, losing 25% HP each time",
    Avatar = "Immune to DoT and vulnerability effects",
    Reinforced = "-50% Full AoE damage",
    Flawless = "-50% Critical Damage",
    Armored = "+100% Critical Damage, but only takes damage from critical hits",
    Cyclone = "-50% Hybrid damage, +25% Hill damage",
    Earthbound = "-50% Hill damage, +25% Ground damage",
    ["Mini Boss"] = "Greatly increased health",
    Boss = "Greatly increased health"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local typeGradient = scope:KeyOf(Colors.Gradients, props.Type)
    local description = scope:KeyOf(DESCRIPTIONS, props.Type)

    local gradient = if props.ScrollingGradient == false
        then typeGradient
        else scope:ScrollingGradient({
            ColorSequence = typeGradient
        })

    return scope:ButtonBase({
        Size = props.Size or UDim2.fromOffset(48, 48),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        LayoutOrder = props.LayoutOrder,
        Active = props.Active,
        Interactable = props.Interactable,
        ZIndex = props.ZIndex,

        [OnEvent("Activated")] = props[OnEvent("Activated")],

        [Keys.Tooltip] = scope:Computed(function(use, scope: typeof(scope))
            local enemyType = use(props.Type)
            local description = use(description)
            return `{Utils.transparency(`[{enemyType}]`, 0.25)} {description}`
        end),

        [Children] = scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = Colors.Black,
            BackgroundTransparency = 0.25,

            [Children] = {
                props[Children],

                scope:New "UICorner" {
                    CornerRadius = CORNER_RADIUS
                },
                SelectionStroke = scope:Computed(function(use, scope: typeof(scope))
                    if use(props.Selected) then
                        return scope:New "UIStroke" {
                            Color = Colors.White,
                            Thickness = 3,

                            [Children] = scope:New "UIGradient" {
                                Color = gradient,
                                Rotation = 45
                            }
                        }
                    end
                end),
                Icon = scope:New "ImageLabel" {
                    Size = UDim2.fromOffset(40, 40),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = 1,
                    Image = scope:Fallback(scope:KeyOf(Images.EnemyTypeIcons, props.Type), ""),
                    ImageTransparency = scope:Computed(function(use, scope: typeof(scope))
                        return if use(props.Selected) ~= false then 0 else 0.5
                    end),

                    [Children] = scope:New "UIGradient" {
                        Color = gradient,
                        Rotation = 45
                    }
                },
                BackgroundGradient = scope:New "Frame" {
                    Size = UDim2.new(1, -4, 1, -4),
                    Position = UDim2.fromOffset(2, 2),
                    BackgroundTransparency = scope:Computed(function(use, scope: typeof(scope))
                        return if use(props.Selected) ~= false then 0.25 else 0.75
                    end),

                    [Children] = {
                        scope:New "UIGradient" {
                            Color = gradient,
                            Transparency = NumberSequence.new(0, 1),
                            Rotation = -90
                        },
                        scope:New "UICorner" {
                            CornerRadius = CORNER_RADIUS - UDim.new(0, 2)
                        }
                    }
                },
                InnerStroke = scope:New "Frame" {
                    Size = UDim2.new(1, -10, 1, -10),
                    Position = UDim2.fromOffset(5, 5),
                    BackgroundTransparency = 1,

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = CORNER_RADIUS - UDim.new(0, 5)
                        },
                        scope:New "UIStroke" {
                            Color = Colors.White,
                            Thickness = 3,
                            Transparency = 0.5,

                            [Children] = scope:New "UIGradient" {
                                Color = gradient,
                                Rotation = 45
                            }
                        }
                    }
                }
            }
        }
    })
end
