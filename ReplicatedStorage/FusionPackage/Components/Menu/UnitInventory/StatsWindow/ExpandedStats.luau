local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Constants = require(Package.Constants)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats)

local Components = {
    Block = require(Package.Components.Base.Block),
    Container = require(Package.Components.Base.Container),
    Slot = require(Package.Components.Base.Slot),
    MinorStatLabel = require(Package.Components.Menu.UnitInventory.MinorStatLabel),
    UnitStatsProcessor = UnitStatsProcessor,
    UnitTotalCost = require(Package.Components.Processors.Asset.UnitTotalCost),
    UnitCostEfficiency = require(Package.Components.Processors.Asset.UnitCostEfficiency)
}

export type Properties = {
    UnitStates: UnitProcessor.State & UnitStatsProcessor.State,
    IsGameUnit: Fusion.UsedAs<boolean>?,
    EquipmentStatMultipliers: Fusion.UsedAs<{ [string]: number }>?
}
local DamageStats = {
    DPS = true,
    CritChance = true,
    CritDamage = true,
    Takedowns = true,
    TotalDamage = true,
    TotalTakedowns = true,
    SkillDisplayName = true,
    SkillDuration = true,
    SkillTicks = true,
    HitboxType = true,
    HitboxSize = true
}
local FarmStats = {
    TotalFarmYen = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local unitStates = props.UnitStates
    local equipmentStatMultipliers = props.EquipmentStatMultipliers
    local hasDamage = scope:IsGreaterThan(unitStates.Damage, 0)
    local hasFarm = scope:IsGreaterThan(unitStates.Farm, 0)

    return {
        LobbyStats = scope:Computed(function(use, scope: typeof(scope))
            if not use(props.IsGameUnit) then
                local unitTotalCost = scope:UnitTotalCost(unitStates)

                return {
                    Crit = scope:Container({
                        Constructor = function(scope: typeof(scope), content: Fusion.Child)
                            return scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Padding = UDim.new(0, 2),
                                LayoutOrder = 100,

                                [Children] = content
                            })
                        end,
                        Content = scope:ForPairs(
                            { "CritChance", "CritDamage", "DPS" },
                            function(use, scope: typeof(scope), index: number, stat: string)
                                if DamageStats[stat] and not use(hasDamage) then
                                    return index
                                end

                                return index,
                                    scope:MinorStatLabel({
                                        Stat = stat,
                                        Value = unitStates[stat],
                                        EquipmentMultiplier = scope:KeyOf(equipmentStatMultipliers, stat),
                                        LayoutOrder = index
                                    })
                            end
                        )
                    }),
                    Cost = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 2),
                        LayoutOrder = 200,

                        [Children] = scope:ForPairs({
                            "PlacementLimit",
                            "Cost",
                            "CostEfficiency",
                            "TotalCost",
                            "TotalCostEfficiency"
                        }, function(use, scope: typeof(scope), index: number, stat: string)
                            local value = unitStates[stat]
                            local isVisible = scope:Computed(function(use, scope: typeof(scope))
                                if string.find(stat, "Total") then
                                    return use(unitStates.Upgrade) ~= 0
                                end
                                return true
                            end)

                            if stat == "TotalCost" then
                                value = unitTotalCost
                            elseif stat == "CostEfficiency" then
                                value = scope:UnitCostEfficiency(
                                    unitStates,
                                    scope:UnitStatsProcessor({
                                        Asset = unitStates.Asset,
                                        Data = unitStates.Data,
                                        Upgrade = unitStates.Upgrade,
                                        UpgradeOffset = -1
                                    })
                                )
                            elseif stat == "TotalCostEfficiency" then
                                value = scope:UnitCostEfficiency(Utils.merge(unitStates, {
                                    Cost = unitTotalCost
                                }))
                            end

                            return index,
                                scope:Computed(function(use, scope: typeof(scope))
                                    if use(isVisible) then
                                        return scope:MinorStatLabel({
                                            Stat = scope:Switch(stat)({
                                                Default = stat,
                                                Cost = scope:Switch(unitStates.Upgrade)({
                                                    Default = "UpgradeCost",
                                                    [0] = "PlacementCost"
                                                }),
                                                CostEfficiency = scope:Switch(unitStates.Upgrade)({
                                                    Default = "UpgradeCostEfficiency",
                                                    [0] = "PlacementCostEfficiency"
                                                })
                                            }),
                                            Value = value,
                                            LayoutOrder = index
                                        })
                                    end
                                end)
                        end)
                    }),
                    Misc = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 2),
                        LayoutOrder = 500,

                        [Children] = scope:ForPairs(
                            { "Worthiness", "TotalTakedowns" },
                            function(use, scope: typeof(scope), index: number, stat: string)
                                if DamageStats[stat] and not use(hasDamage) then
                                    return index
                                end

                                return index,
                                    scope:MinorStatLabel({
                                        Stat = stat,
                                        Value = unitStates[stat],
                                        LayoutOrder = index
                                    })
                            end
                        )
                    })
                }
            end
        end),
        GameStats = scope:Computed(function(use, scope: typeof(scope))
            if use(props.IsGameUnit) then
                local hasEquipment = scope:IsFilled(unitStates.Equipment)

                return {
                    scope:Container({
                        Constructor = function(scope: typeof(scope), content: Fusion.Child)
                            return scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Padding = UDim.new(0, 2),
                                LayoutOrder = 50,

                                [Children] = content
                            })
                        end,
                        Content = scope:ForPairs(
                            { "DPS", "Takedowns", "TotalDamage", "TotalFarmYen" },
                            function(use, scope: typeof(scope), index: number, stat: string)
                                if DamageStats[stat] and not use(hasDamage) then
                                    return index
                                end
                                if FarmStats[stat] and not use(hasFarm) then
                                    return index
                                end

                                local statValue = unitStates[stat] or scope:KeyOf(unitStates.GameData, stat)

                                return index,
                                    scope:MinorStatLabel({
                                        Stat = scope:Switch(stat)({
                                            Default = stat,
                                            TotalDamage = "Total DMG"
                                        }),
                                        Value = statValue,
                                        Gradient = unitStates.Gradient,
                                        LayoutOrder = index
                                    })
                            end
                        )
                    }),
                    Equipment = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasEquipment) then
                            return scope:Block({
                                Size = UDim2.new(1, 0, 0, 64),
                                AutomaticSize = Enum.AutomaticSize.None,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                Padding = UDim.new(0, 6),
                                LayoutOrder = 40,

                                [Children] = {
                                    scope:ForPairs(
                                        scope:StableKeys(unitStates.Equipment),
                                        function(use, scope: typeof(scope), index: string | number)
                                            local equipmentData = scope:KeyOf(unitStates.Equipment, index)

                                            return index,
                                                scope:Slot({
                                                    Size = UDim2.fromOffset(64, 64),
                                                    Data = equipmentData,
                                                    AssetType = "Equipment",
                                                    DisplayType = "Textless",
                                                    LayoutOrder = tonumber(index) or 0
                                                })
                                        end
                                    )
                                }
                            })
                        end
                    end)
                }
            end
        end),
        Attack = scope:Computed(function(use, scope: typeof(scope))
            if not use(hasDamage) then
                return nil
            end

            return scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, 2),
                LayoutOrder = 300,

                [Children] = scope:ForPairs({
                    "SkillDisplayName",
                    "SkillDuration",
                    "SkillTicks",
                    "HitboxType",
                    "HitboxSize"
                }, function(use, scope: typeof(scope), index: number, stat: string)
                    local value = unitStates[stat]

                    if stat == "HitboxSize" then
                        value = scope:Switch(unitStates.HitboxType)({
                            Default = unitStates.HitboxSize,
                            Full = unitStates.Range
                        })
                    end

                    return index,
                        scope:MinorStatLabel({
                            Stat = stat,
                            Value = value,
                            LayoutOrder = index
                        })
                end)
            })
        end),
        Extra = scope:Container({
            Constructor = function(scope: typeof(scope), content: Fusion.Child)
                return scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Padding = UDim.new(0, 2),
                    LayoutOrder = 400,

                    [Children] = content
                })
            end,
            Content = scope:ForPairs(
                Constants.ExtraStats,
                function(use, scope: typeof(scope), index: number, stat: string)
                    local statValue = unitStates[stat] or scope:KeyOf(unitStates.CalculatedStats, stat)
                    local hasStat = scope:Computed(function(use, scope: typeof(scope))
                        local value = use(statValue) or 0
                        return value ~= 0
                    end)

                    return index,
                        scope:Computed(function(use, scope: typeof(scope))
                            if use(hasStat) then
                                return scope:MinorStatLabel({
                                    Stat = stat,
                                    Value = statValue,
                                    EquipmentMultiplier = scope:KeyOf(equipmentStatMultipliers, stat),
                                    LayoutOrder = index
                                })
                            end
                        end)
                end
            )
        }),
        ObtainedAt = scope:MinorStatLabel({
            Stat = "ObtainedAt",
            Value = scope:Computed(function(use)
                local obtainedAt = use(unitStates.ObtainedAt)
                return if obtainedAt then os.date("%b %d, %Y", obtainedAt) else "Unknown"
            end),
            LayoutOrder = 600
        })
    }
end
