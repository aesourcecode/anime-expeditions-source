local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local GameUnitProcessor = require(Package.Components.Processors.GameUnit)
local GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats)
local UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats)
local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    ThrottledCount = require(Package.Components.Processors.ThrottledCount),
    UpgradeBarButton = require(script.Button),
    UnitStatsProcessor = UnitStatsProcessor,
    UnitPassivesProcessor = require(Package.Components.Processors.Asset.UnitPassives),
    UnitAbilitiesProcessor = require(Package.Components.Processors.Asset.UnitAbilities),
    UnitStatusEffectsProcessor = require(Package.Components.Processors.Asset.UnitStatusEffects)
}

type Properties = {
    ButtonSize: Fusion.UsedAs<UDim2>?,
    Yen: Fusion.UsedAs<number>,
    UnitStates: GameUnitProcessor.State & GameUnitStatsProcessor.State,
    IncludePlacement: Fusion.UsedAs<boolean>?,
    AutomaticSize: Fusion.UsedAs<Enum.AutomaticSize>?,
    Disabled: Fusion.UsedAs<boolean>?,
    Padding: Fusion.UsedAs<UDim>?,

    DisableOutline: Fusion.UsedAs<boolean>?,
    OnUpgrade: (upgrade: number) -> nil,
    [any]: any
}
local DefaultProperties = {
    AutomaticSize = Enum.AutomaticSize.None
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local unitStates = props.UnitStates

    local hasYen = scope:IsValid(props.Yen, "number")
    local hoveringUpgradeStates = scope:GetState("UpgradeBar_HoveringUpgradeStates")

    local upgradeTable = scope:Freeze(scope:Computed(function(use, scope: typeof(scope))
        local maxUpgrade = use(unitStates.MaxUpgrade) or 0
        local output = {}

        for upgrade = 0, maxUpgrade do
            output[upgrade] = true
        end
        return output
    end))
    local hasUpgrades = scope:IsGreaterThan(unitStates.MaxUpgrade, 0)

    local upgradeEntries = scope:ForPairs(upgradeTable, function(use, scope: typeof(scope), upgrade: number)
        local states = table.freeze(Utils.merge(
            unitStates,
            scope:UnitStatsProcessor({
                Asset = unitStates.Asset,
                Data = unitStates.Data,
                Upgrade = upgrade,
                Buffs = unitStates.Buffs
            })
        ))

        -- Adjacent buttons share each upgrade's processors. Build a category only when
        -- its color or tooltip needs it, and retain it for this entry's lifetime.
        local passives = scope:Computed(function(use, scope: typeof(scope))
            return scope:UnitPassivesProcessor({ UnitStates = states })
        end)
        local abilities = scope:Computed(function(use, scope: typeof(scope))
            return scope:UnitAbilitiesProcessor({ UnitStates = states })
        end)
        local statusEffects = scope:Computed(function(use, scope: typeof(scope))
            return scope:UnitStatusEffectsProcessor(states)
        end)

        return upgrade,
            table.freeze({
                UnitStates = states,
                Additions = table.freeze({
                    Passives = scope:Computed(function(use)
                        return use(use(passives))
                    end),
                    Abilities = scope:Computed(function(use)
                        return use(use(abilities))
                    end),
                    StatusEffects = scope:Computed(function(use)
                        return use(use(statusEffects))
                    end)
                })
            })
    end)

    local combinedStates = scope:Computed(function(use, scope: typeof(scope))
        local includePlacement = use(props.IncludePlacement)
        local maxUpgrade = use(unitStates.MaxUpgrade) or 0
        local upgradeEntries = use(upgradeEntries)
        local output = {}

        local start = if includePlacement then 0 else 1
        for upgrade = start, maxUpgrade do
            output[upgrade] = table.freeze({
                Upgrade = upgrade,
                Current = upgradeEntries[upgrade].UnitStates,
                Previous = if upgrade > 0 then upgradeEntries[upgrade - 1].UnitStates else nil,
                CurrentAdditions = upgradeEntries[upgrade].Additions,
                PreviousAdditions = if upgrade > 0 then upgradeEntries[upgrade - 1].Additions else nil
            })
        end
        return output
    end)

    local purchaseableUpgrade = scope:Computed(function(use, scope: typeof(scope))
        if use(hasYen) and not use(props.DisableOutline) then
            local combinedStates = use(combinedStates) or {}
            local currentUpgrade = use(unitStates.Upgrade) or 0
            local yen = use(props.Yen)
            local totalCost = 0

            for index = currentUpgrade + 1, #combinedStates do
                local states = combinedStates[index] or {}
                local nextStates: UnitStatsProcessor.State = states.Current
                if not nextStates then
                    continue
                end

                local upgradeCost = use(nextStates.Cost) or 0
                totalCost += upgradeCost

                if totalCost > yen then
                    return index - 1
                end
            end
            return #combinedStates
        end
    end)

    return scope:Computed(function(use, scope: typeof(scope))
        if not use(hasUpgrades) then
            return
        end

        return scope:New "Frame" {
            Size = props.Size,
            AutomaticSize = props.AutomaticSize,
            Position = props.Position,
            AnchorPoint = props.AnchorPoint,
            BackgroundTransparency = 1,
            Parent = props.Parent,
            LayoutOrder = props.LayoutOrder,

            [Children] = {
                props[Children],

                scope:New "UIListLayout" {
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    SortOrder = Enum.SortOrder.LayoutOrder,
                    HorizontalFlex = scope:Switch(props.AutomaticSize)({
                        Default = Enum.UIFlexAlignment.Fill,
                        [Enum.AutomaticSize.X] = Enum.UIFlexAlignment.None,
                        [Enum.AutomaticSize.XY] = Enum.UIFlexAlignment.None
                    }),
                    Padding = props.Padding or UDim.new(0, 6)
                },
                scope:ForValues(combinedStates, function(use, scope: typeof(scope), states)
                    local upgrade = states.Upgrade

                    local isLocked = scope:Computed(function(use, scope: typeof(scope))
                        local currentUpgrade = use(unitStates.Upgrade) or 0
                        if use(hasYen) then
                            return upgrade > currentUpgrade
                        end
                        return upgrade ~= currentUpgrade
                    end)
                    local isSelected = scope:IsEqual(upgrade, unitStates.Upgrade)

                    local costUntilUpgrade = scope:Computed(function(use, scope: typeof(scope))
                        local currentUpgrade = use(unitStates.Upgrade) or 0
                        local combinedStates = use(combinedStates) or {}
                        local output = 0

                        if currentUpgrade < upgrade then
                            for index = currentUpgrade + 1, upgrade do
                                local states = combinedStates[index] or {}
                                local combinedStates: UnitStatsProcessor.State = states.Current
                                if not combinedStates then
                                    continue
                                end

                                local upgradeCost = use(combinedStates.Cost) or 0
                                output += upgradeCost
                            end
                        end
                        return output
                    end)

                    local isOutlined = scope:Computed(function(use, scope: typeof(scope))
                        return use(purchaseableUpgrade) == upgrade and use(unitStates.Upgrade) ~= upgrade
                    end)
                    local zIndex = scope:Computed(function(use, scope: typeof(scope))
                        local isLocked = use(isLocked)
                        if not isLocked then
                            return upgrade + 10
                        end
                        return upgrade
                    end)

                    table.insert(scope, function()
                        local hoveringStates = peek(hoveringUpgradeStates) or {}
                        if hoveringStates.UnitStates == states.Current then
                            hoveringUpgradeStates:set(nil)
                        end
                    end)

                    return scope:UpgradeBarButton({
                        Size = props.ButtonSize,
                        Yen = props.Yen,
                        UnitStates = states.Current,
                        PreviousUnitStates = states.Previous,
                        CurrentAdditions = states.CurrentAdditions,
                        PreviousAdditions = states.PreviousAdditions,
                        CostUntilUpgrade = costUntilUpgrade,
                        Selected = isSelected,
                        Locked = isLocked,
                        Outlined = isOutlined,
                        Disabled = props.Disabled,
                        ZIndex = zIndex,
                        LayoutOrder = upgrade,

                        [Keys.TooltipPosition] = props[Keys.TooltipPosition],

                        [OnEvent("Activated")] = function()
                            props.OnUpgrade(peek(upgrade))
                        end,
                        [OnEvent("MouseEnter")] = function()
                            local currentUpgrade = peek(unitStates.Upgrade) or 0
                            if peek(upgrade) > currentUpgrade then
                                hoveringUpgradeStates:set({
                                    UnitStates = states.Current
                                })
                            end
                        end,
                        [OnEvent("MouseLeave")] = function()
                            local hoveringStates = peek(hoveringUpgradeStates) or {}
                            if hoveringStates.UnitStates == states.Current then
                                hoveringUpgradeStates:set(nil)
                            end
                        end,

                        [Children] = scope:Computed(function(use, scope: typeof(scope))
                            if use(props.AutomaticSize) ~= Enum.AutomaticSize.None then
                                return {
                                    scope:New "UIFlexItem" {
                                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                    },
                                    scope:New "UIAspectRatioConstraint" {
                                        AspectRatio = 2
                                    }
                                }
                            end
                        end)
                    })
                end)
            }
        }
    end)
end
