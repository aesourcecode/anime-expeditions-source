local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local PromptMenu = require(Package.Components.Base.Prompt.Menu)
local Components = {
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    FilterButton = require(Package.Components.Base.PrimaryButton.Filters),
    EquipStates = require(Package.Components.Base.AssetPreview.EquipStates),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    AssetGrid = require(Package.Components.Base.AssetGrid),
    SecondaryActions = require(Package.Components.Base.AssetGrid.SecondaryActions),
    DarkGrayVirtualGrid = require(Package.Components.Base.VirtualGrid.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PromptMenu = require(Package.Components.Base.Prompt.Menu),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    UnitSelectionPrompt = require(Package.Components.Prompts.UnitSelection),
    EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats),
    InventoryLimitProcessor = require(Package.Components.Processors.InventoryLimit),
    AssetFilter = require(Package.Components.Processors.Filters.Assets),
    UnitPreview = require(Package.Components.Menu.UnitInventory.UnitPreview),
    UnitPreviewButton = require(Package.Components.Menu.UnitInventory.UnitPreview.Button),
    SizeButton = require(Package.Components.Menu.UnitInventory.SizeButton),
    EquipmentPreview = require(Package.Components.Menu.ItemInventory.EquipmentPreview),
    SkinPreview = require(Package.Components.Menu.ItemInventory.SkinPreview),
    ItemPreview = require(Package.Components.Menu.ItemInventory.ItemPreview),
    AccessoryPreview = require(Package.Components.Menu.ItemInventory.AccessoryPreview)
}
local Previews = {
    Skin = Components.SkinPreview,
    Equipment = Components.EquipmentPreview,
    AOEColor = Components.ItemPreview,
    Accessory = Components.AccessoryPreview
}

type Properties = PromptMenu.Properties & {
    UnitID: Fusion.Value<string>,
    SelectedID: Fusion.UsedAs<string>?,
    SelectedCategory: Fusion.UsedAs<string>?,
    SelectedIndex: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    Size = Constants.Size.Menu + UDim2.fromOffset(240, 40),
    AutomaticSize = Enum.AutomaticSize.None,
    CornerRadius = UDim.new(0, 8),
    HeaderHeight = 64,
    StackOrder = 1,
    NextStackOrder = true,
    SinkInput = false,
    HideUI = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local promptScope = scope

    -- States
    local searchText = scope:Value()
    local filters = scope:Value({})

    local unitId = scope:Value(peek(props.UnitID))
    local selectedId = scope:Value(peek(props.SelectedID))
    local selectedSlotCategory = scope:Value(peek(props.SelectedCategory))
    local selectedSlotIndex = scope:Value(peek(props.SelectedIndex) or 1)
    local _hasSelection = scope:IsValid(selectedId)
    local upgrade = scope:Value(0)

    local previewConstructor = scope:Switch(selectedSlotCategory)(Previews)
    local assetType = scope:Switch(selectedSlotCategory)({
        Default = selectedSlotCategory,
        AOEColor = "Item"
    })
    local categoryFilters = scope:Switch(selectedSlotCategory)({
        AOEColor = {
            SubType = "AOEColor"
        }
    })

    local rawUnitStates = scope:UnitProcessor({
        ID = unitId,
        Upgrade = upgrade
    })
    local unitStates = Utils.merge(Utils.merge(rawUnitStates, scope:UnitStatsProcessor(rawUnitStates)))
    local equipmentStates = scope:EquipmentProcessor({
        ID = selectedId
    })

    -- Inventory Limits
    local limitStates = scope:InventoryLimitProcessor(assetType)

    -- Auto select correct slot if default slot was not specified
    if peek(props.SelectedID) and not peek(props.SelectedIndex) then
        local equipmentSlotTypes = peek(unitStates.EquipmentSlotTypes) or {}
        local equipmentType = peek(equipmentStates.EquipmentType) or "Regular"

        for index, slotType in equipmentSlotTypes do
            if slotType == equipmentType then
                selectedSlotIndex:set(index)
                break
            end
        end
    end

    -- Styling
    local _intro = scope:Intro(12)
    local gradient = props.Gradient or Colors.Gradients.BrightBlue

    -- Functions
    local assetEquipStates = scope:EquipStates({
        ID = selectedId,
        AssetType = assetType,
        EquippingUnitID = unitStates.ID,
        EquippingSlotIndex = selectedSlotIndex,
        Gradient = gradient
    })

    local function selectUnit()
        scope:UnitSelectionPrompt({
            Gradient = gradient,
            StackOrder = 10,
            OnSelect = function(newId: string)
                unitId:set(newId)
                selectedSlotIndex:set(1)
                selectedId:set(nil)
            end
        })
    end
    local function onQuickEquipSlot(assetStates: AssetDataProcessor.State, slotIndex: number)
        assetEquipStates.OnActivated()
    end

    return scope:PromptMenu(Utils.merge(props, {
        Title = scope:Switch(selectedSlotCategory)({
            Default = selectedSlotCategory,
            Skin = "Skins",
            AOEColor = "AoE Colors",
            Accessory = "Accessories"
        }),
        Gradient = gradient,

        HeaderChildren = {
            scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 12),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 8)
                    },
                    scope:TextBox({
                        Size = UDim2.fromOffset(0, 44),
                        Text = searchText,
                        TextSize = 20,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        }
                    }),
                    scope:FilterButton({
                        Size = UDim2.fromOffset(160, 44),
                        Filters = filters,
                        FilterType = selectedSlotCategory,
                        Gradient = gradient,
                        StackOrder = 10,
                        LayoutOrder = 10
                    })
                }
            })
        },

        [Children] = {
            Equipment = scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 8),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 8),
                        PaddingLeft = UDim.new(0, 8),
                        PaddingRight = UDim.new(0, 8)
                    },
                    UnitView = scope:UnitPreviewButton({
                        Size = UDim2.new(0, 360, 1),
                        UnitStates = unitStates,
                        Upgrade = upgrade,
                        CameraDistance = 14,
                        HideActions = true,
                        DisplaySlotsWhenExpanded = true,
                        SelectedSlot = scope:Computed(function(use, scope: typeof(scope))
                            local selectedSlotCategory = use(selectedSlotCategory)
                            local selectedSlotIndex = use(selectedSlotIndex)
                            return {
                                Type = selectedSlotCategory,
                                Index = selectedSlotIndex
                            }
                        end),
                        OnSlotActivated = function(slotType: string, index: number, assetId: string?)
                            selectedSlotCategory:set(slotType)
                            selectedSlotIndex:set(index)
                            selectedId:set(assetId)
                        end,
                        OnUnequipEquipment = Actions.UnequipEquipment,

                        [OnEvent("Activated")] = selectUnit
                    }),
                    Grid = scope:Block({
                        Size = UDim2.fromScale(0, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 10,
                        ZIndex = 10,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            Grid = scope:DarkGrayVirtualGrid({
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 1,
                                SlotSize = 107,
                                AssetType = assetType,
                                SearchText = searchText,
                                Selection = selectedId,
                                Filters = scope:Merge(filters, categoryFilters),
                                EquippingUnit = unitStates.Asset,
                                EquippingUnitID = unitStates.ID,
                                EquippingSlotIndex = selectedSlotIndex,
                                ScrollingFrameConstructor = Components.AssetGrid,
                                Header = scope:Switch(assetType)({
                                    Item = ""
                                }),
                                PaddingBottom = UDim.new(0, 64),
                                LayoutOrder = 10,

                                OnSlotRightClick = assetEquipStates.OnActivated,

                                Overlay = scope:Block({
                                    Position = UDim2.new(0, 8, 1, -8),
                                    AnchorPoint = Vector2.yAxis,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    Padding = UDim.new(0, 8),

                                    [Children] = {
                                        Labels = scope:Computed(function(use, scope: typeof(scope))
                                            if use(limitStates.HasLimit) then
                                                return scope:SizeButton({
                                                    LimitStates = limitStates,
                                                    StackOrder = props.StackOrder,
                                                    LayoutOrder = 10
                                                })
                                            end
                                        end)
                                    }
                                }),

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        }
                    }),
                    Right = scope:StyledBlock({
                        Size = UDim2.new(0, 420, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 20,

                        Content = {
                            Preview = scope:Computed(function(use, scope: typeof(scope))
                                local constructor = use(previewConstructor)
                                if not constructor then
                                    return
                                end

                                return constructor(scope, {
                                    Size = UDim2.fromScale(1, 1),
                                    ID = selectedId,
                                    Gradient = gradient,
                                    EquippingUnitID = unitStates.ID,
                                    EquippingSlotIndex = selectedSlotIndex,
                                    LayoutOrder = 20
                                })
                            end)
                        }
                    }),
                    scope:SecondaryActions({
                        AssetType = selectedSlotCategory,
                        ID = selectedId,
                        OnSelectUnit = function(newId: string)
                            unitId:set(newId)
                        end,
                        LayoutOrder = 30
                    })
                }
            })
        }
    }))
end
