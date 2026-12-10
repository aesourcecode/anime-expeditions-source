local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local Components = {
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    ButtonBase = require(Package.Components.Base.Button),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    UpgradeBarTooltip = require(Package.Components.Game.UpgradeBar.Tooltip),
    UpgradeAdditions = require(Package.Components.Game.UpgradeBar.UpgradeAdditions)
}

local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats)

type UnitStates = UnitProcessor.State & UnitStatsProcessor.State
type Properties = ButtonBase.Properties & {
    Yen: Fusion.UsedAs<number>,
    UnitStates: UnitStates,
    PreviousUnitStates: UnitStates,
    NewPassives: Fusion.UsedAs<{ string }>,
    NewAbilities: Fusion.UsedAs<{ string }>,
    NewStatusEffects: Fusion.UsedAs<string>,
    CostUntilUpgrade: Fusion.UsedAs<number?>,
    Selected: Fusion.UsedAs<boolean>?,
    Outlined: Fusion.UsedAs<boolean>?,
    Disabled: Fusion.UsedAs<boolean>?,
    Locked: Fusion.UsedAs<boolean>,
    CornerRadius: Fusion.UsedAs<UDim>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AnchorPoint = Vector2.zero,
    DisableScaling = true,
    CornerRadius = UDim.new(0, 3)
}

return function(scope: Fusion.Scope, baseProps: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, baseProps)

    -- States
    local unitStates = props.UnitStates
    local previousUnitStates = props.PreviousUnitStates

    local upgradeAdditions = scope:UpgradeAdditions(props)

    -- Styling
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button, nil, nil, nil, { Spring = true })

    return button:set(scope:ButtonBase(Utils.merge(props, {
        [Keys.Tooltip] = function(scope: typeof(scope))
            local scope = innerScope(scope, Fusion, State, Components)

            return scope:UpgradeBarTooltip(Utils.merge(baseProps, {
                Abilities = upgradeAdditions.Abilities,
                Passives = upgradeAdditions.Passives,
                StatusEffects = upgradeAdditions.StatusEffects,
                NewSkill = upgradeAdditions.NewSkill,
                Gradient = upgradeAdditions.Gradient,
                Disabled = props.Disabled
            }))
        end,

        [OnEvent("Activated")] = scope:Switch(props.Disabled)({
            Default = props[OnEvent("Activated")],
            [true] = function() end
        }),

        Content = {

            Styling = scope:New "Frame" {
                Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 4, 1, 4), buttonStates.Spring),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = scope:Switch(props.Disabled)({
                    Default = Colors.White,
                    [true] = Colors.Gray
                }),

                [Children] = {
                    scope:New "UIGradient" {
                        Color = upgradeAdditions.Gradient,
                        Rotation = 90
                    },
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    Locked = scope:Computed(function(use, scope: typeof(scope))
                        if use(props.Locked) then
                            return scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundColor3 = Color3.new(),
                                BackgroundTransparency = 0.5,
                                ZIndex = 20,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius
                                    }
                                }
                            }
                        end
                    end),
                    Hovering = scope:Computed(function(use, scope: typeof(scope))
                        if use(buttonStates.Hovering) then
                            return scope:Stroke({
                                Thickness = 2,
                                Inset = -2,
                                Color = Colors.White,
                                Transparency = 0,
                                CornerRadius = props.CornerRadius,
                                ZIndex = 10
                            })
                        end
                    end),
                    Outlined = scope:Computed(function(use, scope: typeof(scope))
                        if use(props.Outlined) then
                            return scope:Stroke({
                                Thickness = 2,
                                Inset = -2,
                                Color = Colors.White,
                                Transparency = 0.25,
                                CornerRadius = props.CornerRadius,
                                ZIndex = 10
                            })
                        end
                    end),
                    InnerStroke = scope:New "Frame" {
                        Size = UDim2.new(1, -6, 1, -6),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = 0.65,
                        ZIndex = 20,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius - UDim.new(0, 3)
                            },
                            scope:New "UIGradient" {
                                Transparency = NumberSequence.new({
                                    NumberSequenceKeypoint.new(0, 0),
                                    NumberSequenceKeypoint.new(0.5, 0.75),
                                    NumberSequenceKeypoint.new(1, 0)
                                })
                                -- Rotation = 90,
                            }
                        }
                    },
                    OuterStroke = scope:Stroke({
                        Thickness = 2,
                        Color = Colors.Black,
                        Transparency = 0.25,
                        CornerRadius = props.CornerRadius,
                        ZIndex = 10
                    })
                }
            }
        }
    })))
end
