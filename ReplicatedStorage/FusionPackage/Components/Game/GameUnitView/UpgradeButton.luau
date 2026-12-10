local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local GameUnitProcessor = require(Package.Components.Processors.GameUnit)
local GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats)

local Components = {
    FirstMatchGuideHint = require(Package.Components.Game.FirstMatchGuide.HintOutline),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Frame = require(Package.Components.Base.Frame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    KeyLabel = require(Package.Components.Labels.Key),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    UpgradeBarTooltip = require(Package.Components.Game.UpgradeBar.Tooltip),
    UpgradeAdditions = require(Package.Components.Game.UpgradeBar.UpgradeAdditions),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats)
}

type Properties = {
    UnitStates: GameUnitProcessor.State & GameUnitStatsProcessor.State,
    CurrencyAmount: Fusion.UsedAs<number>?,
    DisplayType: Fusion.UsedAs<"UnitView" | "UnitManager">?,
    HideKeybind: Fusion.UsedAs<boolean>?,
    Locked: Fusion.UsedAs<boolean>?,
    [any]: any
}
local DefaultProperties = {
    Size = UDim2.new(1, 0, 0, 56),
    Color = Colors.Green,
    Text = "Upgrade",
    TextSize = 24,
    DisplayType = "UnitView",
    Locked = false
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local unitStates = props.UnitStates

    local displayType = props.DisplayType
    local hoveringUpgradeStates = scope:GetState("UpgradeBar_HoveringUpgradeStates")
    local currencyAmount = scope:Fallback(props.CurrencyAmount, scope:KeyOf(Dependencies.GamePlayerState, "Yen"))
    local hasInsufficientCurrency = scope:Computed(function(use, scope: typeof(scope))
        local currencyAmount = use(currencyAmount) or 0
        local currencyCost = use(unitStates.Next.Cost) or 0
        return currencyAmount < currencyCost
    end)
    local textGradient = scope:Computed(function(use, scope: typeof(scope))
        if use(hasInsufficientCurrency) and not use(unitStates.IsUnupgradeable) then
            return Colors.Gradients.InsufficientCash
        end
        return Colors.Gradients.SolidWhite
    end)

    local hasNextUpgrade = scope:And(unitStates.HasUpgrade, unitStates.Next.HasUpgrade)
    local isDisabled = scope:Or(
        scope:Not(unitStates.IsOwner),
        unitStates.IsUnupgradeable,
        hasInsufficientCurrency,
        scope:Not(hasNextUpgrade),
        props.Locked
    )

    table.insert(scope, function()
        local hoveringStates = peek(hoveringUpgradeStates) or {}
        if hoveringStates.UnitStates == unitStates then
            hoveringUpgradeStates:set(nil)
        end
    end)

    return scope:PrimaryButton(Utils.merge(props, {
        Text = scope:Computed(function(use, scope: typeof(scope))
            if use(unitStates.IsUnupgradeable) then
                return "Locked"
            end
            if use(hasNextUpgrade) then
                local currencyCost = use(unitStates.Next.Cost) or 0
                return `{Constants.Yen}{Utils.formatNumber(currencyCost)}`
            end
            return "Maxed"
        end),
        TextGradient = textGradient,
        Label = scope:Computed(function(use, scope: typeof(scope))
            local upgrade = use(unitStates.Upgrade) or 0
            local maxUpgrade = use(unitStates.MaxUpgrade) or 1
            return `Upgrade {math.min(upgrade, maxUpgrade)}/{maxUpgrade}`
        end),
        Disabled = isDisabled,
        Interactable = scope:And(hasNextUpgrade, scope:Not(unitStates.IsUnupgradeable), scope:Not(props.Locked)),

        [OnEvent("MouseEnter")] = function()
            hoveringUpgradeStates:set({
                UnitStates = unitStates,
                UseNext = true
            })
        end,
        [OnEvent("MouseLeave")] = function()
            local hoveringStates = peek(hoveringUpgradeStates) or {}
            if hoveringStates.UnitStates == unitStates then
                hoveringUpgradeStates:set(nil)
            end
        end,

        [Keys.Tooltip] = scope:Computed(function(use, scope: typeof(scope))
            if use(hasNextUpgrade) then
                local scope = innerScope(scope, Fusion, State, Components)

                local nextUpgrade = scope:Computed(function(use, scope: typeof(scope))
                    local upgrade = use(unitStates.Upgrade) or 0
                    return upgrade + 1
                end)
                local nextUnitStates = Utils.merge(
                    scope:UnitProcessor({ Asset = unitStates.Asset, Data = unitStates.Data, Upgrade = nextUpgrade }),
                    scope:UnitStatsProcessor({
                        Asset = unitStates.Asset,
                        Data = unitStates.Data,
                        Upgrade = nextUpgrade,
                        Buffs = unitStates.Buffs
                    })
                )
                local upgradeAdditions = scope:UpgradeAdditions({
                    UnitStates = nextUnitStates,
                    PreviousUnitStates = unitStates
                })

                return scope:UpgradeBarTooltip({
                    Yen = currencyAmount,
                    UnitStates = nextUnitStates,
                    PreviousStatStates = unitStates,
                    Passives = upgradeAdditions.Passives,
                    Abilities = upgradeAdditions.Abilities,
                    StatusEffects = upgradeAdditions.StatusEffects,
                    NewSkill = upgradeAdditions.NewSkill,
                    Gradient = upgradeAdditions.Gradient,
                    CostUntilUpgrade = unitStates.Next.Cost,
                    Locked = true
                })
            end
            return "Max Upgrade"
        end),

        [Children] = {
            props[Children],
            scope:FirstMatchGuideHint({
                Action = "Upgrade",
                UnitId = unitStates.GameUnitID
            }),

            scope:Computed(function(use, scope: typeof(scope))
                if use(unitStates.IsOwner) and not use(props.HideKeybind) then
                    return scope:KeyLabel({
                        AnchorPoint = Vector2.new(0.2, 0.2),
                        Input = "UpgradeGameUnit",
                        ZIndex = 20
                    })
                end
            end)
        },

        Overlay = {
            props.Overlay,

            SkillName = scope:Computed(function(use, scope: typeof(scope))
                if not use(unitStates.Next.HasNewSkill) then
                    return
                end

                return scope:StyledTextLabel({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Position = UDim2.fromScale(0.5, 0.95),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Text = scope:Computed(function(use, scope: typeof(scope))
                        local skillName = use(unitStates.Next.SkillDisplayName) or "New Attack"
                        return `+ {skillName}`
                    end),
                    TextTransparency = 0.25,
                    TextSize = 18,
                    TextTruncate = Enum.TextTruncate.SplitWord,
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                    ZIndex = 10
                })
            end)
        }
    }))
end
