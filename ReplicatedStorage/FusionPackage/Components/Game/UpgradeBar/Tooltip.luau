local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local BaseTooltip = require(Package.Components.Tooltips.Base)
local Components = {
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    ButtonBase = require(Package.Components.Base.Button),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    DarkGrayLabel = require(Package.Components.Labels.DarkGrayLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    UnitTotalCost = require(Package.Components.Processors.Asset.UnitTotalCost),
    AbilityLabel = require(Package.Components.Tooltips.AssetTooltip.Equipment.AbilityLabel),
    PassiveLabel = require(Package.Components.Tooltips.AssetTooltip.Equipment.PassiveLabel),
    StatusEffectLabel = require(Package.Components.Tooltips.AssetTooltip.Equipment.StatusEffectLabel),
    AttackLabel = require(Package.Components.Tooltips.AssetTooltip.Equipment.AttackLabel),
    BaseTooltip = require(Package.Components.Tooltips.Base)
}

local AbilityProcessor = require(Package.Components.Processors.Ability)
local PassiveProcessor = require(Package.Components.Processors.Passive)
local StatusEffectProcessor = require(Package.Components.Processors.StatusEffect)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats)

type UnitStates = UnitProcessor.State & UnitStatsProcessor.State
type Properties = BaseTooltip.Properties & {
    Yen: Fusion.UsedAs<number>,
    UnitStates: UnitStates,
    PreviousUnitStates: UnitStates,
    Abilities: { AbilityProcessor.State },
    Passives: { PassiveProcessor.State },
    StatusEffects: { StatusEffectProcessor.State },
    NewSkill: Fusion.UsedAs<string>?,

    Gradient: Fusion.UsedAs<ColorSequence>?,
    CostUntilUpgrade: Fusion.UsedAs<number?>,
    Selected: Fusion.UsedAs<boolean>?,
    Disabled: Fusion.UsedAs<boolean>?,
    Locked: Fusion.UsedAs<boolean>
}
local DefaultProperties: Properties = {
    SubtitleGradient = Colors.Gradients.Yen,
    SubtitleGradientRotation = 90
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local unitStates = props.UnitStates
    local previousUnitStates = props.PreviousUnitStates
    local totalCost = scope:UnitTotalCost(unitStates)

    local hasNewSkill = scope:IsValid(props.NewSkill)
    local hasYen = scope:IsValid(props.Yen, "number")
    local hasSufficientYen = scope:Computed(function(use, scope: typeof(scope))
        local cash = use(props.Yen) or 0
        local costUntilUpgrade = use(props.CostUntilUpgrade) or math.huge
        return cash >= costUntilUpgrade
    end)

    -- Styling
    local yenColor = Colors.Gradients.Yellow.Keypoints[1].Value

    return scope:BaseTooltip(Utils.merge(
        props,
        {
            Title = scope:Computed(function(use, scope: typeof(scope))
                local upgrade = use(unitStates.Upgrade)

                if upgrade == 0 then
                    return `Placement`
                end
                return `Upgrade {upgrade}`
            end),
            Subtitle = scope:Computed(function(use, scope: typeof(scope))
                local upgradeCost = use(unitStates.Cost) or 0
                return `Cost: {Constants.Yen}{Utils.formatNumber(upgradeCost)}`
            end),
            Inputs = scope:Computed(function(use, scope: typeof(scope))
                if use(props.Locked) and not use(props.Disabled) then
                    return {
                        MouseLeftButton = {
                            Text = scope:Computed(function(use, scope: typeof(scope))
                                -- Game Upgrade
                                if use(hasYen) then
                                    local isLocked = use(props.Locked)
                                    if isLocked then
                                        local costUntilUpgrade = use(props.CostUntilUpgrade) or -1
                                        local formattedCost = Utils.underline(
                                            Utils.color(
                                                `{Constants.Yen}{Utils.formatNumber(costUntilUpgrade)}`,
                                                yenColor
                                            )
                                        )
                                        return `Upgrade for {formattedCost}`
                                    end
                                    return `Upgrade Reached`
                                end

                                -- Upgrade Preview
                                local totalCost = use(totalCost) or 0
                                local formattedCost = Utils.underline(
                                    Utils.color(`{Constants.Yen}{Utils.formatNumber(totalCost)}`, yenColor)
                                )

                                local isSelected = use(props.Selected)
                                if not isSelected then
                                    return `Preview Upgrade ({formattedCost})`
                                end
                                return `Already Previewing ({formattedCost})`
                            end),
                            Disabled = scope:Or(props.Selected, scope:And(hasYen, scope:Not(hasSufficientYen)))
                        }
                    }
                end
            end),

            Content = {
                props.Content,

                Attack = scope:Computed(function(use, scope: typeof(scope))
                    if use(hasNewSkill) then
                        return scope:AttackLabel({
                            UnitStates = unitStates
                        })
                    end
                end),
                StatusEffects = scope:ForPairs(
                    props.StatusEffects,
                    function(use, scope: typeof(scope), index: number, statusEffectStates)
                        return index,
                            scope:StatusEffectLabel(Utils.merge(statusEffectStates, {
                                Animated = true,
                                LayoutOrder = 100 + index
                            }))
                    end
                ),
                Passives = scope:ForPairs(
                    props.Passives,
                    function(use, scope: typeof(scope), index: number, passiveStates)
                        return index,
                            scope:PassiveLabel({
                                PassiveStates = passiveStates,
                                UnitStates = unitStates,
                                HideUpgrade = true,
                                Animated = true,
                                LayoutOrder = 200 + index
                            })
                    end
                ),
                Abilities = scope:ForPairs(
                    props.Abilities,
                    function(use, scope: typeof(scope), index: number, abilityStates)
                        return index,
                            scope:AbilityLabel({
                                AbilityStates = abilityStates,
                                UnitStates = unitStates,
                                HideUpgrade = true,
                                Animated = true,
                                LayoutOrder = 300 + index
                            })
                    end
                )
            }
        } :: Properties
    ))
end
