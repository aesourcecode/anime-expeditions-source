local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Keys = require(Package.Keys)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats)

local Components = {
    Block = require(Package.Components.Base.Block),
    InventoryStatLabel = require(Package.Components.Menu.UnitInventory.StatLabel),
    CollapsedStatLabel = require(Package.Components.Menu.UnitInventory.CollapsedStatLabel)
}

export type Properties = {
    UnitStates: UnitProcessor.State & UnitStatsProcessor.State,
    IsDetailed: Fusion.UsedAs<boolean>,
    IsGameUnit: Fusion.UsedAs<boolean>?,
    EquipmentStatMultipliers: Fusion.UsedAs<{ [string]: number }>?
}
local StatOrder = { "Damage", "Farm", "SPA", "Range" }

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local unitStates = props.UnitStates
    local showDetailedStats = props.IsDetailed
    local equipmentStatMultipliers = props.EquipmentStatMultipliers
    local hasDamage = scope:IsGreaterThan(unitStates.Damage, 0)

    -- Styling
    local textXAlignment = scope:Switch(props.IsGameUnit)({
        Default = Enum.TextXAlignment.Right,
        [true] = Enum.TextXAlignment.Center
    })

    return scope:Block({
        Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Padding = UDim.new(0, 4),

        [Children] = {
            Rows = scope:Computed(function(use, scope: typeof(scope))
                local isDetailed = use(showDetailedStats)
                local rows = {}

                for index, stat in StatOrder do
                    local hasStat = scope:Computed(function(use)
                        return (use(unitStates[stat]) or 0) ~= 0
                    end)
                    rows[index] = scope:Computed(function(use, scope: typeof(scope))
                        if not use(hasStat) then
                            return nil
                        end

                        local statProps = {
                            Name = stat,
                            Stat = stat,
                            Value = unitStates[stat],
                            BuffDelta = scope:KeyOf(unitStates.BuffStatDeltas, stat),
                            PotentialInfo = unitStates.StatPotential and unitStates.StatPotential[stat],
                            TextXAlignment = textXAlignment,
                            LayoutOrder = index
                        }
                        if not isDetailed then
                            return scope:CollapsedStatLabel(statProps)
                        end

                        local nextStats = unitStates.Next or {}
                        return scope:InventoryStatLabel(Utils.merge(statProps, {
                            NextValue = scope:Switch(nextStats.HasUpgrade)({
                                [true] = nextStats[stat]
                            }),
                            BuffMultiplier = scope:KeyOf(unitStates.BuffMultipliers, "Multiply", stat),
                            BuffAddition = scope:KeyOf(unitStates.BuffMultipliers, "Add", stat),
                            EquipmentMultiplier = scope:KeyOf(equipmentStatMultipliers, stat)
                        }))
                    end)
                end

                return scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    FillDirection = if isDetailed then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal,
                    HorizontalFlex = if isDetailed then Enum.UIFlexAlignment.None else Enum.UIFlexAlignment.Fill,
                    Padding = UDim.new(0, if isDetailed then 2 else 8),

                    [Children] = rows
                })
            end),
            Crit = scope:Computed(function(use, scope: typeof(scope))
                if not use(props.IsGameUnit) or not use(hasDamage) then
                    return nil
                end

                return scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalFlex = Enum.UIFlexAlignment.Fill,
                    Padding = UDim.new(0, 4),
                    LayoutOrder = 100,

                    [Children] = scope:ForPairs(
                        { "CritChance", "CritDamage" },
                        function(use, scope: typeof(scope), index: number, stat: string)
                            return index,
                                scope:InventoryStatLabel({
                                    Name = stat,
                                    Stat = stat,
                                    Value = unitStates[stat],
                                    BuffDelta = scope:KeyOf(unitStates.BuffStatDeltas, stat),
                                    BuffMultiplier = scope:KeyOf(unitStates.BuffMultipliers, "Multiply", stat),
                                    BuffAddition = scope:KeyOf(unitStates.BuffMultipliers, "Add", stat),
                                    TextXAlignment = textXAlignment,
                                    HideLabel = true,
                                    LayoutOrder = index,

                                    [Keys.TooltipPosition] = Vector2.new(0.5, 0)
                                })
                        end
                    )
                })
            end)
        }
    })
end
