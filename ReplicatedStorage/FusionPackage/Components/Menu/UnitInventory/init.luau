local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local SlotDragInput = require(Package.State.SlotDragInput)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    FilterButton = require(Package.Components.Base.PrimaryButton.Filters),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    VirtualGrid = require(Package.Components.Base.VirtualGrid),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    Menu = require(Package.Components.Base.Menu),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    AssetGrid = require(Package.Components.Base.AssetGrid),
    SellActions = require(Package.Components.Base.AssetGrid.SellActions),
    UnitPreview = require(Package.Components.Menu.UnitInventory.UnitPreview),
    SizeButton = require(Package.Components.Menu.UnitInventory.SizeButton),
    AssetSellRewards = require(Package.Components.Processors.Asset.AssetSellRewards),
    FeedUnitPrompt = require(Package.Components.Prompts.FeedUnit),
    UnitTeamsPrompt = require(Package.Components.Prompts.UnitTeams),
    UnitEquipmentPrompt = require(Package.Components.Prompts.UnitEquipment),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    DropdownActionsPrompt = require(Package.Components.Prompts.DropdownWindow.Actions)
}

type Properties = {
    Visible: Fusion.UsedAs<boolean>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local filters = scope:Value()
    local searchText = scope:Value("")
    local selectedUnitID = scope:Value()
    local playerUnitData = Dependencies.UnitData
    local _lastSelectedIndex = 1

    local selectedUnitData = scope:KeyOf(playerUnitData, selectedUnitID)

    -- Styling
    local _intro = scope:Intro(12, nil, nil, props.Visible)
    local gradient = Colors.Gradients.UnitInventory

    -- Sell Mode
    local sellingUnits = scope:Value({})
    local isSellModeEnabled = scope:GetState("SellModeEnabled")
    isSellModeEnabled:set(false)

    table.insert(scope, function()
        isSellModeEnabled:set(false)
    end)

    local sellValues = scope:ForPairs(sellingUnits, function(use, scope: typeof(scope), unitId: string)
        return unitId, scope:AssetSellRewards({
            Data = scope:KeyOf(playerUnitData, unitId)
        })
    end)

    local function onSlotActivated(unitStates: UnitProcessor.State)
        if not peek(isSellModeEnabled) then
            return
        end

        local data = peek(unitStates.Data)
        if not Dependencies.Information:CanSellAsset(data) then
            return
        end

        local currentUnits = peek(sellingUnits)
        local unitId = peek(unitStates.ID)
        currentUnits[unitId] = not currentUnits[unitId] or nil
        sellingUnits:set(currentUnits)
    end
    local function onSlotDragSelected(unitId: Types.UnitID, unitData: Types.UnitData, isSelected: boolean)
        if not peek(isSellModeEnabled) then
            return
        end
        if not Dependencies.Information:CanSellAsset(unitData) then
            return
        end

        local currentUnits = peek(sellingUnits)
        currentUnits[unitId] = isSelected or nil
        sellingUnits:set(currentUnits)
    end
    local function onSlotRightClicked(unitStates: UnitProcessor.State)
        if peek(isSellModeEnabled) then
            return
        end
        local unitId = peek(unitStates.ID)
        local unitData = peek(unitStates.Data)

        if unitData.Equipped then
            Actions.UnequipUnit(unitId)
        else
            Actions.EquipUnit(unitId)
        end
    end

    scope:Observer(isSellModeEnabled):onChange(function()
        sellingUnits:set({})
    end)
    scope:BindAction("PromptSellUnit", function()
        local unitId = peek(selectedUnitID)
        local _thread = coroutine.running()

        scope:ConfirmationPrompt({
            Title = "Sell Confirmation",
            Text = `Are you sure you would like to sell this unit?`,
            SubText = Utils.transparency(Utils.color("You will PERMANENTLY lose this unit!", Colors.Red), 0),
            DeclineText = "Sell Unit",
            Icon = Images.Icons_26px.Trash,
            UnitID = unitId,
            StackOrder = 2,

            OnDecline = function()
                Actions.SellUnit(unitId)
            end,
            OnCancel = function() end
        })
    end)

    -- Inventory / Hotbar Dragging
    local inventoryWindow = scope:Value()
    local canDragUnits = scope:Computed(function(use)
        local hotbar = use(Dependencies.HotbarState) or {}
        return hotbar.UnitManagement == true and not use(isSellModeEnabled) and use(props.Visible) ~= false
    end)
    local inventoryDrop = SlotDragInput(scope, {
        GuiObject = inventoryWindow,
        DragEnabled = false,
        DragOverEnabled = canDragUnits,
        Accepts = function(dragState)
            return dragState.ID == "HotbarUnit" and dragState.Data.DragSource == "Hotbar"
        end
    })
    table.insert(
        scope,
        inventoryDrop.DragEndedOn:Connect(function(dragState)
            if not peek(canDragUnits) then
                return
            end
            local data = dragState.Data
            local hotbar = peek(Dependencies.HotbarState) or {}
            local slot = (hotbar.Slots or {})[tostring(data.SlotNumber)]
            if data.ID and slot and slot.ID == data.ID then
                Actions.UnequipUnit(data.ID)
            end
        end)
    )

    -- Functions
    scope:BindAction("UpgradeUnit", function()
        scope:FeedUnitPrompt({
            UnitData = selectedUnitData,
            OnConfirm = function(...)
                Actions.FeedUnit(peek(selectedUnitID), ...)
            end
        })
    end)
    scope:BindAction("UnitTeams", function()
        scope:UnitTeamsPrompt({
            Gradient = Colors.Gradients.UnitInventory
        })
    end)
    scope:BindAction("EditEquipment", function(slotType: string, index: number, assetId: string?)
        scope:UnitEquipmentPrompt({
            UnitID = selectedUnitID,
            SelectedID = assetId,
            SelectedCategory = slotType,
            SelectedIndex = index
        })
    end)
    scope:BindAction("UnitInventory_SelectSlotFromUnitID", function(unitId: string)
        local unitData = peek(playerUnitData) or {}
        if not unitData[unitId] then
            return
        end

        filters:set(nil)
        searchText:set("")
        selectedUnitID:set(unitId)
    end)
    local function promptUnequipAll()
        local options = { "All Units", "Non-Farms" }
        local actions = {}

        for index, option in options do
            table.insert(actions, {
                Text = option,
                Gradient = Colors.Gradients.Red,
                TextSize = 22,
                FontFace = Font.fromName("FredokaOne"),
                OnActivated = function()
                    Actions.UnequipAll(index == 2)
                end
            })
        end

        scope:DropdownActionsPrompt({
            AnchorPoint = Vector2.new(0.5, 1),
            Constructor = Components.DarkGrayButton,
            Actions = actions,
            StackOrder = 10
        })
    end

    return inventoryWindow:set(scope:Menu({
        Size = Constants.Size.Menu + UDim2.fromOffset(80, 40),
        Position = props.Position or UDim2.fromScale(0.5, 0.475),
        AnchorPoint = props.AnchorPoint,
        Title = "Units",
        HeaderHeight = 64,
        HeaderIcon = Images.MenuIcons.UnitInventory,
        Gradient = gradient,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Visible = props.Visible,
        Parent = props.Parent,

        OnClose = function()
            Actions.ToggleMenu("UnitInventory")
        end,

        HeaderChildren = {
            scope:Block({
                Size = UDim2.fromScale(1, 1),
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 12),

                [Children] = {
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
                        FilterType = "Unit",
                        Gradient = gradient,
                        LayoutOrder = 10
                    })
                }
            })
        },

        [Children] = {
            scope:New "UIListLayout" {
                FillDirection = Enum.FillDirection.Horizontal,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 8)
            },
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 8),
                PaddingRight = UDim.new(0, 8)
            },
            Content = scope:Block({
                Size = UDim2.fromScale(0, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 8),

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    UnitGrid = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,

                        Content = scope:Computed(function(use, scope: typeof(scope))
                            if use(props.Visible) ~= false then
                                return scope:AssetGrid({
                                    AssetType = "Unit",
                                    Selection = selectedUnitID,
                                    Filters = filters,
                                    SearchText = searchText,
                                    SellMode = isSellModeEnabled,
                                    SelectedIDs = sellingUnits,
                                    SellingIDs = sellingUnits,
                                    SlotSize = 132,
                                    DragID = "InventoryUnit",
                                    DraggingEnabled = canDragUnits,
                                    DragSelectionEnabled = isSellModeEnabled,
                                    Gradient = Colors.Gradients.UnitInventory,
                                    Visible = props.Visible,

                                    SlotInputs = function(use, assetStates: AssetDataProcessor.State)
                                        if use(isSellModeEnabled) then
                                            return {
                                                Drag = {
                                                    Text = "Quick Select"
                                                }
                                            }
                                        end

                                        local isEquipped = use(assetStates.Equipped)
                                        return {
                                            Drag = if use(canDragUnits)
                                                then {
                                                    Text = "Drag to Hotbar"
                                                }
                                                else nil,
                                            MouseRightButton = {
                                                Text = if isEquipped then "Unequip from Team" else "Equip to Team"
                                            }
                                        }
                                    end,

                                    OnSlotActivated = onSlotActivated,
                                    OnSlotDragSelected = onSlotDragSelected,
                                    OnSlotRightClick = onSlotRightClicked,

                                    [Children] = {
                                        scope:New "UIPadding" {
                                            PaddingLeft = UDim.new(0, 12),
                                            PaddingTop = UDim.new(0, 16),
                                            PaddingBottom = UDim.new(0, 120)
                                        }
                                    }
                                })
                            end
                        end),
                        Overlay = {
                            Labels = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Position = UDim2.fromScale(0, 1),
                                AnchorPoint = Vector2.yAxis,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalFlex = Enum.UIFlexAlignment.SpaceBetween,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingBottom = UDim.new(0, 4)
                                    },
                                    scope:New "Frame" {
                                        LayoutOrder = 10
                                    },
                                    scope:SizeButton({})
                                }
                            })
                        },

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    Footer = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Position = UDim2.fromScale(0, 1),
                        AnchorPoint = Vector2.yAxis,
                        Padding = UDim.new(0, 12),
                        LayoutOrder = 10,
                        ZIndex = 50,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingBottom = UDim.new(0, 6)
                            },
                            DefaultActions = scope:Computed(function(use, scope: typeof(scope))
                                if not use(isSellModeEnabled) then
                                    return scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                        Padding = UDim.new(0, 8),
                                        LayoutOrder = 10,

                                        [Children] = {
                                            UnequipAll = scope:PrimaryButton({
                                                Size = UDim2.fromOffset(0, 52),
                                                Text = "Unequip All",
                                                TextSize = 22,
                                                Gradient = Colors.Gradients.Red,

                                                [OnEvent("Activated")] = promptUnequipAll
                                            }),
                                            Teams = scope:PrimaryButton({
                                                Size = UDim2.fromOffset(0, 52),
                                                Text = "Teams",
                                                TextSize = 22,
                                                Gradient = Colors.Gradients.Purple,
                                                LayoutOrder = 10,

                                                [OnEvent("Activated")] = Actions.UnitTeams
                                            }),
                                            QuickSell = scope:PrimaryButton({
                                                Size = UDim2.fromOffset(0, 52),
                                                Text = "Quick Sell",
                                                TextSize = 22,
                                                Gradient = Colors.Gradients.Yellow,
                                                LayoutOrder = 20,

                                                [OnEvent("Activated")] = function()
                                                    isSellModeEnabled:set(not peek(isSellModeEnabled))
                                                end
                                            })
                                        }
                                    })
                                end
                            end),
                            SellActions = scope:SellActions({
                                AssetType = "Unit",
                                SellingIDs = sellingUnits,
                                IsSelling = isSellModeEnabled,
                                LayoutOrder = 20
                            })
                        }
                    })
                }
            }),
            UnitPreview = scope:Computed(function(use, scope: typeof(scope))
                if use(props.Visible) ~= false then
                    return scope:UnitPreview({
                        Size = UDim2.new(0, 460, 1, 0),
                        ID = selectedUnitID,
                        Gradient = gradient,
                        OnSlotActivated = Actions.EditEquipment,
                        OnUnequipEquipment = Actions.UnequipEquipment,
                        LayoutOrder = 20,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 6),
                                PaddingBottom = UDim.new(0, 6)
                            }
                        }
                    })
                end
            end)
        }
    }))
end
