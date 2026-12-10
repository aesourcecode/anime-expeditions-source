local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Block = require(Package.Components.Base.Block)
local Components = {
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    FilterButton = require(Package.Components.Base.PrimaryButton.Filters),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    GrayStrokeBlock = require(Package.Components.Base.StyledBlock.GrayStroke),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    DarkGrayVirtualGrid = require(Package.Components.Base.VirtualGrid.DarkGray),
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    AssetGrid = require(Package.Components.Base.AssetGrid),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    UnitPassivesPrompt = require(Package.Components.Prompts.UnitPassives),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    UnitPassivesProcessor = require(Package.Components.Processors.Asset.UnitPassives),
    UnitAbilitiesProcessor = require(Package.Components.Processors.Asset.UnitAbilities),
    ControlLabel = require(Package.Components.Game.SandboxControls.ControlLabel)
}

type Properties = Block.Properties & {
    Gradient: Fusion.UsedAs<ColorSequence>
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal
}
local persistentData = {
    Level = 1,
    Ascension = 0,
    PlacementLimit = 1,
    Shiny = false,
    OverrideStatsEnabled = false,
    StatPotential = {
        Damage = {
            Potential = "C",
            Range = 0
        },
        Range = {
            Potential = "C",
            Range = 0
        },
        SPA = {
            Potential = "C",
            Range = 0
        }
    },
    Trait = nil
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local currentUpdate = Dependencies.Information.Update
    local updateOffset = Dependencies.Information.SandboxUpdateOffset
    local hasCommandAccess = Dependencies.Information:HasCommandAccess()

    -- States
    local selectedUnit = scope:Value()
    local searchText = scope:Value()
    local filters = scope:Value()

    local indexedUnits = scope:KeyOf(Dependencies.PlayerData, "Index", "Unit")
    local sandboxPlacementLimit = scope:KeyOf(Dependencies.GamePlayerState, "PlacementLimits", selectedUnit)

    local unitData = scope:Value(persistentData)
    local sandboxUnits = scope:Computed(function(use, scope: typeof(scope))
        local assets = Dependencies.Information.Units
        local indexedUnits = use(indexedUnits) or {}
        local output = {}

        for assetName, assetInfo in assets do
            if not indexedUnits[assetName] then
                if assetInfo.Hidden then
                    continue
                end
                if not hasCommandAccess and assetInfo.Update + updateOffset > currentUpdate then
                    continue
                end
            end

            output[assetName] = { Asset = assetName }
        end
        return output
    end)
    local unitStates = scope:UnitProcessor({
        Asset = selectedUnit,
        Data = unitData
    })
    local unitPassives = scope:UnitPassivesProcessor({ UnitStates = unitStates, IgnoreUpgradeRequirements = true })
    local unitAbilities = scope:UnitAbilitiesProcessor({ UnitStates = unitStates, IgnoreUpgradeRequirements = true })
    local hasPassives = scope:IsFilled(unitPassives)
    local hasAbilities = scope:IsFilled(unitAbilities)
    local hasPassiveOrAbility = scope:Or(hasPassives, hasAbilities)

    -- Parameters
    local maxLevel = Dependencies.Information.UnitLevelInfo.MaxLevel
    local traitArray = scope:Computed(function(use, scope: typeof(scope))
        local traits = Dependencies.Information.Traits.TraitData
        local output = {}

        for trait in traits do
            table.insert(output, trait)
        end
        table.sort(output, function(a, b)
            local infoA, infoB = use(traits[a]), use(traits[b])

            local rarityA = infoA.Rarity or "Rare"
            local rarityB = infoB.Rarity or "Rare"
            local orderA = Constants.OrderedRarities[rarityA] or 0
            local orderB = Constants.OrderedRarities[rarityB] or 0
            if orderA ~= orderB then
                return orderA < orderB
            end

            local chanceA = infoA.Chance or 0
            local chanceB = infoB.Chance or 0
            if chanceA ~= chanceB then
                return chanceA > chanceB
            end
            return a < b
        end)
        table.insert(output, 1, "None")
        return output
    end)

    local hasAscension = scope:IsEqual(unitStates.Rarity, "Mythic")
    local equipmentSlotCount = scope:Length(unitStates.EquipmentSlotTypes)
    local overrideStatsEnabled = scope:KeyOf(unitData, "OverrideStatsEnabled")

    local parameters = scope:Computed(function(use, scope: typeof(scope))
        local output = {
            {
                Parameter = "Level",
                InputType = "Slider",
                Min = 1,
                Max = maxLevel,
                Step = 1
            },
            {
                Parameter = "Damage",
                DisplayName = "Damage (%)",
                InputType = "Slider",
                Min = Dependencies.Information.StatPotential.Stats.Damage.F.Multiplier[1],
                Max = Dependencies.Information.StatPotential.Stats.Damage.Z.Multiplier[2],
                Step = 0.1
            },
            {
                Parameter = "SPA",
                DisplayName = "SPA (%)",
                InputType = "Slider",
                Min = Dependencies.Information.StatPotential.Stats.SPA.F.Multiplier[1],
                Max = Dependencies.Information.StatPotential.Stats.SPA.Z.Multiplier[2],
                Step = 0.1
            },
            {
                Parameter = "Range",
                DisplayName = "Range (%)",
                InputType = "Slider",
                Min = Dependencies.Information.StatPotential.Stats.Range.F.Multiplier[1],
                Max = Dependencies.Information.StatPotential.Stats.Range.Z.Multiplier[2],
                Step = 0.1
            },
            {
                Parameter = "PlacementLimit",
                DisplayName = "Max Placement",
                InputType = "Slider",
                Min = math.min(1, 15),
                Max = 15,
                Step = 1
            },
            {
                Parameter = "Trait",
                InputType = "Dropdown",
                Options = traitArray
            }
        }

        if use(hasAscension) then
            table.insert(output, 2, {
                Parameter = "Ascension",
                InputType = "Slider",
                Min = 0,
                Max = 3,
                Step = 1
            })
        end
        local equipmentSlotCount = use(equipmentSlotCount) or 0
        if equipmentSlotCount > 0 then
            for index = 1, equipmentSlotCount do
                table.insert(output, {
                    Parameter = `Equipment{index}`,
                    DisplayName = `Equipment #{index}`,
                    InputType = "Equipment",
                    SlotIndex = index
                })
            end
        end

        table.insert(output, {
            Parameter = "Shiny",
            InputType = "Toggle"
        })
        table.insert(output, {
            Parameter = "OverrideStatsEnabled",
            DisplayName = "Enable Stat Override",
            InputType = "Toggle"
        })
        if use(overrideStatsEnabled) then
            table.insert(output, {
                Parameter = "OverrideDamage",
                DisplayName = "Force Damage",
                InputType = "Slider",

                Min = 0,
                Max = 100_000,
                Step = 100
            })

            table.insert(output, {
                Parameter = "OverrideRange",
                DisplayName = "Force Range",
                InputType = "Slider",

                Min = 0,
                Max = 250,
                Step = 10
            })

            table.insert(output, {
                Parameter = "OverrideSPA",
                DisplayName = "Force SPA",
                InputType = "Slider",

                Min = 0,
                Max = 30,
                Step = 0.1
            })
        end

        return output
    end)

    -- Styling
    local gradient = props.Gradient

    -- Functions
    local function onPlaceUnit()
        local unitName = peek(selectedUnit)
        local unitData = table.clone(peek(unitData))

        if not unitData.OverrideStatsEnabled then
            unitData.OverrideStats = nil
        end

        local equipmentSlotCount = peek(equipmentSlotCount) or 0
        if equipmentSlotCount < 3 then
            for index = equipmentSlotCount + 1, 3 do
                unitData[`Equipment{index}`] = nil
            end
        end

        Actions.Sandbox_PlaceUnit(Utils.merge(unitData, {
            Asset = unitName,
            MaxPlacements = unitData.PlacementLimit,
            PlacementLimit = nil
        }))
    end

    local function onClearUnits()
        Actions.Sandbox_ClearUnits()
    end

    local function promptViewUnitPassives()
        scope:UnitPassivesPrompt({
            Passives = unitPassives,
            Abilities = unitAbilities,
            UnitStates = unitStates
        })
    end

    local OVERRIDE_STAT_KEYS = {
        OverrideDamage = "Damage",
        OverrideSPA = "SPA",
        OverrideRange = "Range"
    }

    -- local function onParameterChanged(parameter: string, newValue: any) local data =
    -- peek(unitData)

    --  if newValue == "None" then newValue = nil end if data.StatPotential[parameter]
    --  then local potentialData =
    --  Dependencies.Information.StatPotential:GetPotentialFromValue(parameter, newValue)
    --  data.StatPotential[parameter] = potentialData else data[parameter] = newValue end
    --  unitData:set(data) end

    local function onParameterChanged(parameter: string, newValue: any)
        local data = peek(unitData)

        if newValue == "None" then
            newValue = nil
        end
        if OVERRIDE_STAT_KEYS[parameter] then
            data.OverrideStats = data.OverrideStats or {}
            data.OverrideStats[OVERRIDE_STAT_KEYS[parameter]] = newValue
        elseif data.StatPotential[parameter] then
            local potentialData = Dependencies.Information.StatPotential:GetPotentialFromValue(parameter, newValue)
            data.StatPotential[parameter] = potentialData
        else
            data[parameter] = newValue
        end
        unitData:set(data)
    end

    scope:Observer(hasAscension):onBind(function()
        if not peek(hasAscension) then
            onParameterChanged("Ascension", 0)
        end
    end)

    local function updatePlacementLimit()
        local placementLimit = math.min(peek(unitStates.PlacementLimit) or 1, 15)
        local sandboxPlacementLimit = peek(sandboxPlacementLimit)
        onParameterChanged("PlacementLimit", sandboxPlacementLimit or placementLimit)
    end
    scope:Observer(unitStates.PlacementLimit):onChange(updatePlacementLimit)
    scope:Observer(unitStates.Asset):onChange(updatePlacementLimit)
    scope:Observer(sandboxPlacementLimit):onChange(updatePlacementLimit)

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            Left = scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 12),

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 8),

                        [Children] = {
                            scope:TextBox({
                                Text = searchText,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            scope:FilterButton({
                                Size = UDim2.fromOffset(120, 0),
                                Filters = filters,
                                FilterType = "Unit",
                                Gradient = gradient,
                                StackOrder = 2,
                                LayoutOrder = 10,

                                [Children] = scope:New "UIFlexItem" {
                                    ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                }
                            })
                        }
                    }),
                    Content = scope:DarkGrayVirtualGrid({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        BackgroundTransparency = 1,
                        FillDirection = Enum.FillDirection.Horizontal,
                        ScrollingFrameConstructor = Components.AssetGrid,
                        Assets = sandboxUnits,
                        AssetType = "Unit",
                        Selection = selectedUnit,
                        SearchText = searchText,
                        Filters = filters,
                        LayoutOrder = 10,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    scope:Block({
                        Size = UDim2.new(1, 0, 0, 64),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalFlex = Enum.UIFlexAlignment.Fill,
                        Padding = UDim.new(0, 12),
                        LayoutOrder = 20,

                        [Children] = {
                            scope:PrimaryButton({
                                Size = UDim2.fromScale(1, 1),
                                Text = "Clear All Units",
                                TextSize = 24,
                                Gradient = Colors.Gradients.Grey,

                                [OnEvent("Activated")] = onClearUnits
                            }),
                            scope:PrimaryButton({
                                Size = UDim2.fromScale(1, 1),
                                Text = "View Passives & Abilities",
                                TextSize = 24,
                                Gradient = Colors.Gradients.Grey,
                                Disabled = scope:Not(hasPassiveOrAbility),
                                LayoutOrder = 10,

                                [OnEvent("Activated")] = promptViewUnitPassives
                            })
                        }
                    })
                }
            }),
            Right = scope:StyledBlock({
                Size = UDim2.new(0, 420, 1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 12),
                LayoutOrder = 10,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    scope:DarkGrayBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8)
                            },
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = "Unit Properties",
                                TextSize = 20,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                            })
                        }
                    }),
                    scope:DarkGrayScrollingFrame({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        BackgroundTransparency = 0.25,
                        StyledBlockConstructor = Components.BlackBlock,
                        Padding = UDim.new(0, 6),
                        LayoutOrder = 10,

                        Content = {
                            scope:ForPairs(
                                scope:StableKeys(parameters),
                                function(use, scope: typeof(scope), index: string)
                                    local parameterInfo = scope:KeyOf(parameters, index)
                                    local parameter = scope:KeyOf(parameterInfo, "Parameter")

                                    local statPotentialData = scope:KeyOf(unitData, "StatPotential", parameter)
                                    local statPotentialValue = scope:Computed(function(use, scope: typeof(scope))
                                        local statPotentialData = use(statPotentialData) or {}
                                        local potential, range = statPotentialData.Potential, statPotentialData.Range
                                        if potential and range then
                                            local parameter = use(parameter)
                                            return Dependencies.Information.StatPotential:GetStatValue(
                                                parameter,
                                                potential,
                                                range
                                            )
                                        end
                                    end)

                                    local overrideValue = scope:Computed(function(use, scope: typeof(scope))
                                        local parameter = use(parameter)
                                        local overrideKey = OVERRIDE_STAT_KEYS[parameter]
                                        if not overrideKey then
                                            return nil
                                        end
                                        local overrideStats = use(unitData).OverrideStats or {}
                                        return overrideStats[overrideKey] or 0
                                    end)

                                    return index,
                                        scope:ControlLabel({
                                            Size = UDim2.new(1, 0, 0, 0),
                                            Info = parameterInfo,
                                            Value = scope:Fallback(
                                                statPotentialValue,
                                                overrideValue,
                                                scope:KeyOf(unitData, parameter),
                                                "None"
                                            ),
                                            UnitStates = unitStates,
                                            Gradient = gradient,
                                            LayoutOrder = index,

                                            OnChange = function(newValue: any)
                                                onParameterChanged(peek(parameter), newValue)
                                            end
                                        })
                                end
                            )
                        },
                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.new(1, 0, 0, 64),
                        Text = "Place Unit",
                        TextSize = 24,
                        Gradient = Colors.Gradients.Green,
                        LayoutOrder = 100,

                        [OnEvent("Activated")] = onPlaceUnit
                    })
                },
                Styling = scope:RoundFrame({
                    BackgroundColor3 = Colors.DarkerGray,
                    CornerRadius = Constants.CornerRadius.Menu,
                    CornerPosition = Vector2.new(1, 1),

                    [Children] = scope:New "UIGradient" {
                        Transparency = NumberSequence.new(0.5, 0),
                        Rotation = 90
                    }
                })
            })
        }
    }))
end
