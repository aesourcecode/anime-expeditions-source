local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

const CATEGORY_GROUPS = {
    Items = { "Item", "Portal" },
    Unit = { "Equipment", "Skin", "Accessory" },
    Player = { "Mount", "Emote" }
}

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    FilterButton = require(Package.Components.Base.PrimaryButton.Filters),
    Stroke = require(Package.Components.Base.Stroke),
    VirtualGrid = require(Package.Components.Base.VirtualGrid),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayVirtualGrid = require(Package.Components.Base.VirtualGrid.DarkGray),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    Menu = require(Package.Components.Base.Menu),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    AssetGrid = require(Package.Components.Base.AssetGrid),
    ItemPreview = require(Package.Components.Menu.ItemInventory.ItemPreview),
    SellActions = require(Package.Components.Base.AssetGrid.SellActions),
    SecondaryActions = require(Package.Components.Base.AssetGrid.SecondaryActions),
    EquipmentPreview = require(Package.Components.Menu.ItemInventory.EquipmentPreview),
    AssetPreview = require(Package.Components.Base.AssetPreview),
    SkinPreview = require(Package.Components.Menu.ItemInventory.SkinPreview),
    MountPreview = require(Package.Components.Menu.ItemInventory.MountPreview),
    EmotePreview = require(Package.Components.Menu.ItemInventory.EmotePreview),
    PortalPreview = require(Package.Components.Menu.ItemInventory.PortalPreview),
    AccessoryPreview = require(Package.Components.Menu.ItemInventory.AccessoryPreview),
    SizeButton = require(Package.Components.Menu.UnitInventory.SizeButton),
    UnitSelectionPrompt = require(Package.Components.Prompts.UnitSelection),
    InventoryLimitProcessor = require(Package.Components.Processors.InventoryLimit),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
}
local Previews = {
    Default = Components.ItemPreview,
    Equipment = Components.EquipmentPreview,
    Skin = Components.SkinPreview,
    Mount = Components.MountPreview,
    Emote = Components.EmotePreview,
    Portal = Components.PortalPreview,
    Accessory = Components.AccessoryPreview
}

type Properties = {
    Selection: Fusion.UsedAs<any>?,
    Category: Fusion.UsedAs<string>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local searchText = scope:Value("")
    local selectedId = scope:Value(peek(props.Selection))
    local selectedCategory = scope:Value(peek(props.Category) or "Item")
    local assetType = selectedCategory
    local filters = scope:Value()

    local assetStates = scope:AssetDataProcessor({
        ID = selectedId,
        AssetType = assetType
    })

    -- Styling
    local _intro = scope:Intro(12)
    local gradient = Colors.Gradients.ItemInventory
    local previewConstructor = scope:Switch(selectedCategory)(Previews)

    -- Inventory Limits
    local limitStates = scope:InventoryLimitProcessor(assetType)

    -- Sell Mode
    local sellingIDs = scope:Value({})
    local isSellModeEnabled = scope:GetState("SellMode", false)

    local function onSlotActivated(assetStates: AssetDataProcessor.State)
        if not peek(isSellModeEnabled) then
            return
        end
        if peek(assetStates.Equipped) or peek(assetStates.Locked) then
            return
        end

        local currentIDs = peek(sellingIDs)
        local unitId = peek(assetStates.ID)
        currentIDs[unitId] = not currentIDs[unitId] or nil
        sellingIDs:set(currentIDs)
    end
    local function onSlotDragSelected(assetId: string, assetData: {}, isSelected: boolean)
        if not peek(isSellModeEnabled) then
            return
        end
        if peek(assetData.Equipped) or peek(assetData.Locked) then
            return
        end

        local currentIDs = peek(sellingIDs)
        currentIDs[assetId] = isSelected or nil
        sellingIDs:set(currentIDs)
    end
    scope:Observer(isSellModeEnabled):onChange(function()
        sellingIDs:set({})
    end)
    scope:Observer(selectedCategory):onChange(function()
        isSellModeEnabled:set(false)
    end)

    -- Actions
    scope:BindAction("PromptUnitSelection", function(title: string?, filters: {}, navigation: boolean?)
        local thread = coroutine.running()

        scope:UnitSelectionPrompt({
            Title = title,
            Gradient = gradient,
            Filters = filters,
            Navigation = navigation,

            OnSelect = function(unitId: string)
                coroutine.resume(thread, unitId)
            end,
            OnClose = function()
                coroutine.resume(thread)
            end
        })
        return coroutine.yield(thread)
    end)
    scope:BindAction("ToggleSellMode", function()
        isSellModeEnabled:set(not peek(isSellModeEnabled))
    end)

    return scope:Menu({
        Size = Constants.Size.Menu + UDim2.fromOffset(160, 40),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = "Items",
        HeaderIcon = Images.MenuIcons.ItemInventory,
        Gradient = gradient,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        OnClose = function()
            Actions.ToggleMenu("ItemInventory")
        end,

        HeaderChildren = {
            scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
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
                        FilterType = assetType,
                        Gradient = gradient,
                        LayoutOrder = 10
                    })
                }
            })
        },

        [Children] = {
            scope:New "UIListLayout" {
                FillDirection = Enum.FillDirection.Horizontal,
                SortOrder = Enum.SortOrder.LayoutOrder
            },
            Categories = scope:StyledBlock({
                Size = UDim2.new(0, 240, 1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 16),
                ZIndex = 50,

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 8),
                        PaddingLeft = UDim.new(0, 8),
                        PaddingRight = UDim.new(0, 8)
                    },
                    scope:ForPairs(
                        { "Items", "Unit", "Player" },
                        function(use, scope: typeof(scope), groupIndex: number, categoryGroup: string)
                            local categories = CATEGORY_GROUPS[categoryGroup]

                            return groupIndex,
                                scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Padding = UDim.new(0, 8),
                                    LayoutOrder = groupIndex,

                                    [Children] = {
                                        scope:ForPairs(categories, function(
                                            use,
                                            scope: typeof(scope),
                                            index: number,
                                            category: string
                                        )
                                            local selectedGradient = scope:Switch(selectedCategory)({
                                                Default = Colors.Gradients.DarkGrey,
                                                [category] = gradient
                                            })

                                            return index,
                                                scope:PrimaryButton({
                                                    Size = UDim2.new(1, 0, 0, 52),
                                                    Text = scope:Switch(category)({
                                                        Default = `{category}s`,
                                                        Equipment = "Equipment",
                                                        Accessory = "Accessories"
                                                    }),
                                                    TextSize = 22,
                                                    Icon = scope:Switch(category)({
                                                        Item = Images.Icons_26px.Backpack,
                                                        Equipment = Images.Icons_26px.Sword,
                                                        Skin = Images.Icons_26px.Shirt,
                                                        Accessory = Images.Icons_26px.Hat,
                                                        Mount = Images.Icons_26px.Wagon,
                                                        Emote = Images.Icons_26px.Sparkles,
                                                        Portal = Images.Icons_26px.Portal
                                                    }),
                                                    Gradient = selectedGradient,
                                                    LayoutOrder = 10,

                                                    [OnEvent("Activated")] = function()
                                                        selectedCategory:set(category)
                                                    end
                                                })
                                        end)
                                    }
                                })
                        end
                    )
                },
                Styling = {
                    scope:RoundFrame({
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.DarkerGray,
                        CornerRadius = Constants.CornerRadius.Menu,
                        CornerPosition = Vector2.new(0, 1)
                    })
                }
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 12),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 8),
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    Grid = scope:StyledBlock({
                        Size = UDim2.new(1, 0, 1, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 8),

                        Content = {
                            scope:DarkGrayVirtualGrid({
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 1,
                                AssetType = assetType,
                                SlotSize = 130,
                                SearchText = searchText,
                                Selection = selectedId,
                                SellMode = isSellModeEnabled,
                                SelectedIDs = sellingIDs,
                                SellingIDs = sellingIDs,
                                Filters = filters,
                                ScrollingFrameConstructor = Components.AssetGrid,
                                PaddingBottom = UDim.new(0, 64),

                                OnSlotActivated = onSlotActivated,
                                OnSlotDragSelected = onSlotDragSelected,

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
                                                    LayoutOrder = 10
                                                })
                                            end
                                        end)
                                    }
                                }),

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            scope:SellActions({
                                Size = UDim2.new(1, 0, 0, 56),
                                AssetType = assetType,
                                SellingIDs = sellingIDs,
                                IsSelling = isSellModeEnabled
                            })
                        },

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    Preview = scope:Computed(function(use, scope: typeof(scope))
                        local constructor = use(previewConstructor)
                        if not constructor then
                            return
                        end

                        return constructor(scope, {
                            Size = UDim2.new(0, 360, 1, 0),
                            ID = selectedId,
                            AssetType = assetType,
                            Gradient = gradient,
                            LayoutOrder = 20
                        })
                    end),
                    Actions = scope:SecondaryActions({
                        AssetType = assetType,
                        AssetStates = assetStates,
                        SellModeAllowed = true,
                        OnSelectUnit = Actions.SelectSlotFromUnitID,
                        LayoutOrder = 30,
                        ZIndex = 100
                    })
                }
            })
        }
    })
end
