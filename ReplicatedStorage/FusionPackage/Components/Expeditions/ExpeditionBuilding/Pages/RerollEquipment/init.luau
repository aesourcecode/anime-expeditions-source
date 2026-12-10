local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment)
local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    FilterButton = require(Package.Components.Base.PrimaryButton.Filters),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    GrayStrokeBlock = require(Package.Components.Base.StyledBlock.GrayStroke),
    DarkGrayVirtualGrid = require(Package.Components.Base.VirtualGrid.DarkGray),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    AssetGrid = require(Package.Components.Base.AssetGrid),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    DirectionalBurst = require(Package.Components.Effects.DirectionalBurst),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    EquipmentPreview = require(Package.Components.Menu.ItemInventory.EquipmentPreview),
    CurrencyDisplay = require(Package.Components.Shop.CurrencyDisplay),
    EquipmentStatLabel = require(Package.Components.Tooltips.AssetTooltip.Equipment.StatLabel),
    EquipmentPassiveLabel = require(Package.Components.Tooltips.AssetTooltip.Equipment.PassiveLabel),
    EquipmentAbilityLabel = require(Package.Components.Tooltips.AssetTooltip.Equipment.AbilityLabel),
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment),
    AssetSearcher = require(Package.Components.Processors.Searchers.Assets),
    AssetFilter = require(Package.Components.Processors.Filters.Assets),
    AssetSorter = require(Package.Components.Processors.Sorters.Assets),
    StatIndexPrompt = require(Package.Components.Expeditions.ExpeditionBuilding.Pages.RerollEquipment.StatIndexPrompt),
    StatFilterPrompt = require(
        Package.Components.Expeditions.ExpeditionBuilding.Pages.RerollEquipment.StatFilterPrompt
    ),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation)
}

type Properties = {
    BuildingStates: ExpeditionBuildingProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    [any]: any
}
type LabelRowProperties = {
    EquipmentStates: EquipmentProcessor.State,
    StatIndex: Fusion.UsedAs<number>?,
    Locked: Fusion.UsedAs<boolean>,
    LayoutOrder: Fusion.UsedAs<number>,
    LabelConstructor: (...any) -> GuiObject,
    OnLocked: () -> (),
    [any]: any
}

local function LabelRow(scope: Fusion.Scope, props: LabelRowProperties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local equipmentStates = props.EquipmentStates
    local constructor = props.LabelConstructor

    local labelStates = Utils.merge(props.PassiveStates or props.AbilityStates, props.EquipmentStates)
    local _statValue = scope:KeyOf(labelStates, "Stat", props.StatIndex)
    local lockItem = Dependencies.Information.Equipment.LockItem

    scope:Observer(props.Locked):onChange(function()
        scope:PlaySound("LockStat", 0.1)
    end)

    -- Styling
    local lockGradient = Colors.Gradients.FireGradient
    local gradient =
        scope:Fallback(scope:KeyOf(labelStates, "Gradient"), scope:KeyOf(labelStates, "Gradients", props.StatIndex))
    local shineParent = scope:Value()

    -- Functions
    local function shineSwipe(shineGradient: Fusion.UsedAs<ColorSequence>?)
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.8,
            Gradient = shineGradient or gradient,
            Lifetime = 0.5,
            Rotation = 0,
            CornerRadius = props.CornerRadius,
            Parent = shineParent
        })
    end
    scope:Observer(equipmentStates.RerollAmount):onChange(function()
        if peek(props.Locked) then
            return
        end
        Utils.debounceCall(0.25, false, shineSwipe)
    end)
    scope:Observer(props.Locked):onChange(function()
        if peek(props.Locked) then
            shineSwipe(lockGradient)
        end
    end)

    return scope:Block({
        Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 8),
        LayoutOrder = props.LayoutOrder,

        [Children] = {
            Label = constructor(
                scope :: Fusion.Scope,
                Utils.merge(props, {
                    Size = UDim2.new(1, 0, 0, 48),
                    LayoutOrder = 0,

                    Overlay = {
                        Locked = scope:Computed(function(use, scope: typeof(scope))
                            if use(props.Locked) then
                                return {
                                    scope:New "Frame" {
                                        Size = UDim2.fromScale(1, 1),
                                        BackgroundColor3 = Colors.Black,
                                        BackgroundTransparency = 0.25,

                                        [Children] = {
                                            scope:New "UICorner" {
                                                CornerRadius = UDim.new(0, 4)
                                            }
                                        }
                                    },
                                    scope:Stroke({
                                        Thickness = 2,
                                        Inset = -2,
                                        Color = Colors.White,
                                        CornerRadius = UDim.new(0, 4),

                                        [Children] = scope:New "UIGradient" {
                                            Color = scope:ScrollingGradient({
                                                ColorSequence = lockGradient,
                                                Keypoints = 4
                                            })
                                        }
                                    }),
                                    scope:Block({
                                        Size = UDim2.fromScale(1, 1),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        ZIndex = 10,

                                        [Children] = {
                                            scope:Icon_26px({
                                                Icon = Images.Icons_26px.Locked,

                                                [Children] = scope:New "UIGradient" {
                                                    Color = scope:ScrollingGradient({
                                                        ColorSequence = lockGradient,
                                                        Keypoints = 4
                                                    })
                                                }
                                            }),
                                            scope:StyledTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Position = UDim2.fromScale(0.5, 0.5),
                                                AnchorPoint = Vector2.new(0.5, 0.5),
                                                Text = "Stat Locked",
                                                TextSize = 22,
                                                TextGradient = scope:ScrollingGradient({
                                                    ColorSequence = lockGradient,
                                                    Keypoints = 4
                                                }),
                                                GradientRotation = 0,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                                LayoutOrder = 10,

                                                [Children] = scope:New "UIPadding" {
                                                    PaddingLeft = UDim.new(0, 4)
                                                }
                                            }),
                                            scope:StyledTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = " (1x",
                                                TextSize = 22,
                                                TextTransparency = 0.25,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                                LayoutOrder = 20
                                            }),
                                            scope:AssetIcon({
                                                Size = UDim2.fromOffset(28, 28),
                                                Asset = lockItem,
                                                LayoutOrder = 25
                                            }),
                                            scope:StyledTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = "per roll)",
                                                TextSize = 22,
                                                TextTransparency = 0.25,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                                LayoutOrder = 30
                                            })
                                        }
                                    })
                                }
                            end
                        end),
                        ShineParent = shineParent:set(scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundTransparency = 1,
                            ZIndex = 10
                        })
                    },
                    [Children] = {
                        props[Children],

                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }
                })
            ),
            scope:PrimaryButton({
                Size = UDim2.fromOffset(48, 48),
                Icon = scope:Switch(props.Locked)({
                    Default = Images.Icons_26px.Unlocked,
                    [true] = Images.Icons_26px.Locked
                }),
                Gradient = scope:Switch(props.Locked)({
                    Default = Colors.Gradients.Grey,
                    [true] = lockGradient
                }),
                LayoutOrder = 10,
                ZIndex = 10,

                [OnEvent("Activated")] = props.OnLocked,

                [Children] = scope:New "UIFlexItem" {
                    ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                }
            })
        }
    })
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local buildingStates = props.BuildingStates

    local filters = scope:Value({})
    local searchText = scope:Value("")
    local selectedId = scope:Value()
    local isSelected = scope:Value(false)

    local equipmentStates = scope:EquipmentProcessor({
        ID = selectedId,
        DisplayQuality = true
    })
    local lockedValues = scope:Value({
        Stats = {},
        Passives = {},
        Abilities = {}
    })

    local hasSelection = scope:IsValid(selectedId)
    local rerollItem = Dependencies.Information.Equipment.RerollItem
    local lockItem = Dependencies.Information.Equipment.LockItem
    local statFilters = scope:Merge(
        Dependencies.Information.Settings.Default.EquipmentStatFiltering,
        scope:KeyOf(Dependencies.PlayerData, "Settings", "EquipmentStatFiltering")
    )

    local requiredLocks = scope:Computed(function(use, scope: typeof(scope))
        local lockedValues = use(lockedValues)
        local count = 0

        for _, values in lockedValues do
            for _ in values do
                count += 1
            end
        end
        return count
    end)
    local lockItemStates = scope:ItemProcessor({
        Asset = lockItem
    })
    local hasInsufficientLocks = scope:IsLessThan(lockItemStates.OwnedAmount, requiredLocks)

    local isFiltered = scope:Computed(function(use, scope: typeof(scope))
        local statRarities = use(equipmentStates.Rarities) or {}
        local abilities = use(equipmentStates.Abilities) or {}
        local passives = use(equipmentStates.Passives) or {}
        local lockedValues = use(lockedValues)
        local statFilters = use(statFilters) or {}

        for index, rarity in statRarities do
            if lockedValues.Stats[tostring(index)] then
                continue
            end

            local rarity = use(rarity)
            if statFilters[rarity] then
                return true
            end
        end
        for _, values in { { passives, lockedValues.Passives }, { abilities, lockedValues.Abilities } } do
            local list, locked = values[1], values[2]

            for index, states in list do
                local rarity = use(states.Rarity) or {}

                if locked[tostring(index)] then
                    continue
                end
                if statFilters[rarity] then
                    return true
                end
            end
        end
        return false
    end)

    -- Clear locked values when selection changed
    scope:Observer(isSelected):onChange(function()
        local rawValues = peek(lockedValues)
        for _, values in rawValues do
            table.clear(values)
        end
        lockedValues:set(rawValues)
    end)

    -- Styling
    local gradient = Colors.Gradients.FireGradient
    local effectParent = scope:Value()
    -- local scaleSpring = scope:Spring(scope:Value(1), 25)

    -- Reroll Animation
    local oldId, lastAmount = nil, peek(equipmentStates.RerollAmount) or 0

    local function rollEffect()
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.8,
            Gradient = gradient,
            Lifetime = 0.5,
            Rotation = 0,
            CornerRadius = Constants.CornerRadius.Block,
            Parent = effectParent
        })
        scope:DirectionalBurst({
            Size = UDim2.fromScale(1.5, 1),
            Gradient = gradient,
            Count = 6,
            Lifetime = 2,
            Direction = Vector2.xAxis,
            Parent = effectParent
        })
    end
    scope:Observer(equipmentStates.Data):onChange(function()
        local newData = peek(equipmentStates.Data) or {}
        local newId = peek(selectedId)
        local newAmount = newData.RerollAmount or 0

        if oldId == newId and newAmount > lastAmount then
            scope:PlaySound("RerollStat", 0.1)
            Utils.debounceCall(0.25, false, rollEffect)
        end
        oldId, lastAmount = newId, newAmount
    end)

    -- Confirmation Prompt
    local lastConfirmationAmount
    local isRolling

    local function confirmReroll()
        local thread = coroutine.running()
        local textScope = scope.deriveScope(scope, Fusion, State, Components)
        local promptScope = scope:ConfirmationPrompt({
            Title = "Stat Filter",
            Text = `Are you sure you would like to roll off of these stats?`,
            SubText = "This equipment currently has a filtered stat!",
            Assets = { equipmentStates.Data },
            AcceptText = "Confirm",
            DelayTime = 0.5,
            StackOrder = 2,

            OnClose = function()
                textScope:doCleanup()
            end,
            OnAccept = function()
                local confirmationAmount = lastAmount
                lastConfirmationAmount = confirmationAmount
                coroutine.resume(thread, true)

                task.delay(0.5, function()
                    if lastConfirmationAmount == confirmationAmount then
                        lastConfirmationAmount = nil
                    end
                end)
            end,
            OnCancel = function()
                coroutine.resume(thread, false)
            end
        })

        -- If trait changed to a non filtered one, close prompt
        textScope:Observer(equipmentStates.Data):onChange(function()
            if peek(isFiltered) then
                coroutine.resume(thread)
                promptScope:doCleanup()
                textScope:doCleanup()
            end
        end)

        return coroutine.yield()
    end

    -- Functions

    local function onRerollEquipment()
        if isRolling then
            return
        end
        if lastConfirmationAmount == lastAmount then
            return
        end

        local isSkipping = false
        isRolling = true

        -- Check if any current stat grades are filtered
        if peek(isFiltered) then
            isSkipping = confirmReroll()

            if not isSkipping then
                isRolling = false
                return
            end
        end

        local lockedValues = peek(lockedValues)
        local equipmentId = peek(selectedId)
        Actions.ExpeditionBuilding_RerollEquipment(equipmentId, lockedValues, isSkipping)
        isRolling = false
    end
    local function onLockValue(valueType: string, valueIndex: number)
        local rawValues = peek(lockedValues)
        local typeValues = rawValues[valueType]
        local stringIndex = tostring(valueIndex)

        if typeValues[stringIndex] then
            typeValues[stringIndex] = nil
        else
            typeValues[stringIndex] = true
        end
        lockedValues:set(rawValues)
    end
    local function onPromptIndex()
        scope:StatIndexPrompt({})
    end
    local function onPromptFilters()
        scope:StatFilterPrompt({})
    end
    local function onSelectEquipment()
        isSelected:set(true)
    end
    local function onBack()
        isSelected:set(false)
    end

    return {
        Selection = scope:Computed(function(use, scope: typeof(scope))
            if not use(isSelected) then
                return scope:Block({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,
                    Padding = UDim.new(0, 8),

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        },
                        scope:Block({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            Padding = UDim.new(0, 8),

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                },
                                scope:Block({
                                    Size = UDim2.new(1, 0, 0, 44),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                    Padding = UDim.new(0, 8),

                                    [Children] = {
                                        scope:TextBox({
                                            Size = UDim2.fromOffset(0, 44),
                                            Text = searchText,
                                            TextSize = 20,
                                            Icon = Images.Icons_26px.Search
                                        }),
                                        scope:FilterButton({
                                            Size = UDim2.fromScale(1, 1),
                                            Filters = filters,
                                            FilterType = "Equipment",
                                            Gradient = gradient,
                                            HideText = true,
                                            LayoutOrder = 10,

                                            [Children] = {
                                                scope:New "UIFlexItem" {
                                                    FlexMode = Enum.UIFlexMode.None
                                                },
                                                scope:New "UIAspectRatioConstraint" {}
                                            }
                                        })
                                    }
                                }),
                                scope:DarkGrayVirtualGrid({
                                    BackgroundTransparency = 1,
                                    AssetType = "Equipment",
                                    SlotSize = 116,
                                    Filters = filters,
                                    SearchText = searchText,
                                    Selection = selectedId,
                                    LayoutOrder = 10,

                                    ScrollingFrameConstructor = Components.AssetGrid,

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                })
                            }
                        }),
                        scope:Block({
                            Size = UDim2.new(0, 400, 1, 0),
                            AutomaticSize = Enum.AutomaticSize.None,
                            Padding = UDim.new(0, 8),
                            LayoutOrder = 10,

                            [Children] = {
                                scope:EquipmentPreview({
                                    Size = UDim2.fromScale(1, 1),
                                    EquipmentStates = equipmentStates,
                                    Gradient = gradient,
                                    HideActions = true,

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                }),
                                scope:PrimaryButton({
                                    Size = UDim2.new(1, 0, 0, 64),
                                    Text = scope:Switch(equipmentStates.IsRerollable)({
                                        [false] = "No Rerollable Stats",
                                        [true] = "Select Equipment"
                                    }),
                                    TextSize = 24,
                                    Gradient = Colors.Gradients.Green,
                                    Disabled = scope:Or(
                                        scope:Not(hasSelection),
                                        scope:Not(equipmentStates.IsRerollable)
                                    ),
                                    LayoutOrder = 20,

                                    [OnEvent("Activated")] = onSelectEquipment
                                })
                            }
                        })
                    }
                })
            end
        end),
        Reroll = scope:Computed(function(use, scope: typeof(scope))
            if use(isSelected) then
                -- Stat/Passive/Ability Labels Constructed outside of component hierarchy
                -- since locking logic relies on label count
                local labels = {
                    Stats = scope:Computed(function(use, scope: typeof(scope))
                        if use(equipmentStates.HasStats) then
                            return scope:ForPairs(
                                scope:StableKeys(equipmentStates.Stats),
                                function(use, scope: typeof(scope), index: number)
                                    local statIndex =
                                        scope:Fallback(scope:KeyOf(equipmentStates.RawStats, index, "Stat"), 1)
                                    local statValues =
                                        scope:KeyOf(equipmentStates.Info, "Stats", index, "Values", statIndex)
                                    local min, max = scope:KeyOf(statValues, "Min"), scope:KeyOf(statValues, "Max")
                                    local isHidden = scope:IsEqual(min, max)

                                    return index,
                                        scope:Computed(function(use, scope: typeof(scope))
                                            if not use(isHidden) then
                                                return LabelRow(scope, {
                                                    EquipmentStates = equipmentStates,
                                                    StatIndex = index,
                                                    Locked = scope:KeyOf(lockedValues, "Stats", tostring(index)),
                                                    LabelConstructor = Components.EquipmentStatLabel,
                                                    LayoutOrder = index * 10,

                                                    OnLocked = function()
                                                        onLockValue("Stats", index)
                                                    end
                                                })
                                            end
                                        end)
                                end
                            )
                        end
                    end),
                    Passives = scope:Computed(function(use, scope: typeof(scope))
                        if use(equipmentStates.HasPassives) then
                            return scope:ForPairs(
                                equipmentStates.Passives,
                                function(use, scope: typeof(scope), index: number, passiveStates)
                                    return index,
                                        scope:Computed(function(use, scope: typeof(scope))
                                            if use(passiveStates.HasRandomizedParameters) then
                                                return LabelRow(scope, {
                                                    EquipmentStates = equipmentStates,
                                                    PassiveStates = passiveStates,
                                                    Locked = scope:KeyOf(lockedValues, "Passives", tostring(index)),
                                                    LabelConstructor = Components.EquipmentPassiveLabel,
                                                    LayoutOrder = index * 10 + 1000,

                                                    OnLocked = function()
                                                        onLockValue("Passives", index)
                                                    end
                                                })
                                            end
                                        end)
                                end
                            )
                        end
                    end),
                    Abilities = scope:Computed(function(use, scope: typeof(scope))
                        if use(equipmentStates.HasAbilities) then
                            return scope:ForPairs(
                                equipmentStates.Abilities,
                                function(use, scope: typeof(scope), index: number, abilityStates)
                                    return index,
                                        scope:Computed(function(use, scope: typeof(scope))
                                            if use(abilityStates.HasRandomizedParameters) then
                                                return LabelRow(scope, {
                                                    EquipmentStates = equipmentStates,
                                                    AbilityStates = abilityStates,
                                                    Locked = scope:KeyOf(lockedValues, "Abilities", tostring(index)),
                                                    LabelConstructor = Components.EquipmentAbilityLabel,
                                                    LayoutOrder = index * 10 + 2000,

                                                    OnLocked = function()
                                                        onLockValue("Abilities", index)
                                                    end
                                                })
                                            end
                                        end)
                                end
                            )
                        end
                    end)
                }
                local rerollableStatCount = scope:Computed(function(use, scope: typeof(scope))
                    local count = 0

                    for _, labelStates in labels do
                        local labelStates = use(use(labelStates))
                        if not labelStates then
                            continue
                        end

                        for index, label in labelStates do
                            if use(label) then
                                count += 1
                            end
                        end
                    end
                    return count
                end)
                local isLockingAll = scope:IsEqual(requiredLocks, rerollableStatCount)

                -- Override 'Back' button to instead go back to selection
                scope:BindAction("RerollEquipment_Back", function()
                    onBack()
                    return true
                end)

                return scope:Block({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    Padding = UDim.new(0, 8),

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        },
                        Currencies = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalFlex = Enum.UIFlexAlignment.Fill,
                            Padding = UDim.new(0, 8),

                            [Children] = {
                                scope:CurrencyDisplay({
                                    Size = UDim2.fromOffset(280, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Currency = rerollItem,
                                    BackgroundColor3 = Colors.DarkerGray
                                }),
                                scope:CurrencyDisplay({
                                    Size = UDim2.fromOffset(280, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Currency = lockItem,
                                    BackgroundColor3 = Colors.DarkerGray,
                                    LayoutOrder = 10
                                })
                            }
                        }),
                        Top = scope:StyledBlock({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 24),
                            LayoutOrder = 10,

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, 24),
                                    PaddingBottom = UDim.new(0, 24),
                                    PaddingLeft = UDim.new(0, 24),
                                    PaddingRight = UDim.new(0, 24)
                                },
                                Left = scope:Block({
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    Padding = UDim.new(0, 12),

                                    [Children] = {
                                        scope:Slot({
                                            Size = UDim2.fromOffset(180, 180),
                                            AssetType = "Equipment",
                                            Data = scope:KeyOf(Dependencies.EquipmentData, selectedId),
                                            Shining = true,

                                            [OnEvent("Activated")] = onBack,

                                            [Children] = scope:New "UIScale" {
                                                Scale = 240 / 180
                                            }
                                        }),
                                        scope:PrimaryButton({
                                            Size = UDim2.fromOffset(0, 56),
                                            Icon = Images.Icons_26px.Change,
                                            Text = "Change",
                                            TextSize = 22,
                                            Gradient = Colors.Gradients.Grey,

                                            [OnEvent("Activated")] = onBack,

                                            [Children] = scope:New "UIFlexItem" {
                                                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                            }
                                        })
                                    }
                                }),
                                Stats = scope:DarkGrayScrollingFrame({
                                    Size = UDim2.fromScale(1, 1),
                                    AutomaticCanvasSize = Enum.AutomaticSize.Y,
                                    BackgroundTransparency = 0.25,
                                    Padding = UDim.new(0, 12),
                                    StyledBlockConstructor = Components.BlackBlock,
                                    LayoutOrder = 10,

                                    Content = labels,

                                    [Children] = {
                                        scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    }
                                })
                            },
                            Styling = effectParent:set(scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundColor3 = Colors.DarkerGray,
                                BackgroundTransparency = 0.5,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = Constants.CornerRadius.Tooltip
                                    },
                                    scope:New "Frame" {
                                        Size = UDim2.fromScale(1, 1),
                                        BackgroundTransparency = 0.5,
                                        ZIndex = 5,

                                        [Children] = {
                                            scope:New "UICorner" {
                                                CornerRadius = Constants.CornerRadius.Tooltip
                                            },
                                            scope:New "UIGradient" {
                                                Color = gradient,
                                                Transparency = NumberSequence.new(1, 0),
                                                Rotation = 90
                                            }
                                        }
                                    },
                                    scope:DirectionalSpecks({
                                        Size = UDim2.fromScale(1, 1),
                                        Count = 24,
                                        Gradient = gradient,
                                        Direction = -Vector2.yAxis
                                    }),
                                    scope:Stroke({
                                        Thickness = 2,
                                        Inset = 2,
                                        Color = Colors.White,
                                        CornerRadius = Constants.CornerRadius.Tooltip,
                                        ZIndex = 10,

                                        [Children] = scope:New "UIGradient" {
                                            Color = gradient,
                                            Transparency = NumberSequence.new(0.75, 0),
                                            Rotation = 90
                                        }
                                    })
                                }
                            }),

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        }),
                        Footer = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 8),
                            LayoutOrder = 100,

                            [Children] = {
                                scope:PrimaryButton({
                                    Size = UDim2.fromOffset(180, 56),
                                    Position = UDim2.new(1, 8, 0, 0),
                                    AnchorPoint = Vector2.zero,
                                    Text = "Index",
                                    TextSize = 24,
                                    Gradient = Colors.Gradients.Grey,

                                    [OnEvent("Activated")] = onPromptIndex
                                }),
                                scope:BuyButton({
                                    Size = UDim2.fromOffset(360, 72),
                                    BuyText = scope:Computed(function(use, scope: typeof(scope))
                                        if not use(equipmentStates.IsRerollable) then
                                            return "Unable to Reroll"
                                        end
                                        if use(hasInsufficientLocks) then
                                            return "Insufficient Locks"
                                        end
                                        if use(isLockingAll) then
                                            return "All Stats Locked"
                                        end
                                        return "Reroll Stats"
                                    end),
                                    Currency = rerollItem,
                                    Price = 1,
                                    TextSize = 26,
                                    Gradient = gradient,
                                    RepeatActivationInterval = Dependencies.Information.Equipment.RerollDebounce,
                                    RepeatActivationKey = selectedId,
                                    Disabled = scope:Or(
                                        hasInsufficientLocks,
                                        isLockingAll,
                                        scope:Not(equipmentStates.IsRerollable)
                                    ),
                                    LayoutOrder = 10,

                                    [Keys.Tooltip] = "Hold to Auto Reroll",
                                    [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                                    [OnEvent("Activated")] = onRerollEquipment
                                }),
                                scope:PrimaryButton({
                                    Size = UDim2.fromOffset(180, 56),
                                    Position = UDim2.new(1, 8, 0, 0),
                                    AnchorPoint = Vector2.zero,
                                    Text = "Filters",
                                    TextSize = 24,
                                    Gradient = Colors.Gradients.Grey,
                                    LayoutOrder = 20,

                                    [OnEvent("Activated")] = onPromptFilters
                                })
                            }
                        })
                    }
                })
            end
        end)
    }
end
