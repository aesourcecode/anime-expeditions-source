local EmoteTypes = require(game:GetService("ReplicatedStorage").Shared.EmoteRuntime.Types)
local Package = script:FindFirstAncestor("FusionPackage")

local CameraMath = require(script.CameraMath)
local Collection = require(script.Collection)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local SelectionPreview = require(script.SelectionPreview)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local Out = Fusion.Out
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    FilterButton = require(Package.Components.Base.PrimaryButton.Filters),
    AssetCollection = require(script.AssetCollection),
    CosmeticInventory = require(script.CosmeticInventory),
    EquipmentPanel = require(script.EquipmentPanel),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    TextBox = require(Package.Components.Base.TextBox),
    Slot = require(Package.Components.Base.Slot),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    EmoteProcessor = require(Package.Components.Processors.Asset.Emote),
    SelectionPreview = SelectionPreview,
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    BuilderIcon = require(Package.Components.Icons.BuilderIcon),
    VirtualGrid = require(Package.Components.Base.VirtualGrid),
    Scene = require(script.Scene)
}

export type SlotDefinition = SelectionPreview.SlotDefinition
export type Item = SelectionPreview.Item

export type Properties = {
    Slots: Fusion.UsedAs<{ SlotDefinition }>,
    Inventory: Fusion.UsedAs<{ [string]: Item }>,
    Equipped: Fusion.UsedAs<{ [string]: string }>,
    AvatarModel: Fusion.UsedAs<Model?>,
    SceneryModel: Fusion.UsedAs<Model?>?,
    Animation: Fusion.UsedAs<any>?,
    EmoteExtraData: Fusion.UsedAs<EmoteTypes.ExtraData>?,
    PlayerName: Fusion.UsedAs<string>,
    OverheadData: Fusion.UsedAs<{ [string]: any }>?,
    Username: Fusion.UsedAs<string>?,
    PreviewPlayer: Player?,
    Visible: Fusion.UsedAs<boolean>?,
    Busy: Fusion.UsedAs<boolean>?,
    Status: Fusion.UsedAs<string>?,
    Parent: Instance?,
    OnEquip: (slotId: string, itemId: string) -> (),
    OnUnequip: (slotId: string) -> (),
    OnClose: () -> ()
}

local Parameters = {
    Gradient = Colors.Gradients.BrightBlue,
    CollectionWidth = 580,
    PreviewLeft = 418,
    PreviewRight = 620,
    GridColumns = 5,
    GridInset = 16,
    GridScrollBarWidth = 6,
    SlotGap = 12,
    GridBackgroundTransparency = 0.5,
    BodyFont = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
    MetaColor = Color3.fromRGB(196, 208, 220)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Selection
    local selectedSlotId = scope:Value(nil)
    local selectedItemId = scope:Value(nil)
    local emoteReplay = scope:Value(0)
    local searchText = scope:Value("")
    local filters = scope:Value({})
    local canvasPosition = scope:Value(Vector2.zero)
    local slots = props.Slots
    local cosmetics = scope:CosmeticInventory({
        Inventory = props.Inventory,
        Slots = slots
    })
    local inventory = cosmetics.Inventory
    local equipped = props.Equipped
    local visible = if props.Visible == nil then true else props.Visible

    local selectedSlot = scope:Computed(function(use)
        local selected = use(selectedSlotId)
        for _, definition in use(slots) do
            if definition.Id == selected then
                return definition
            end
        end
        return nil
    end)
    local equippedItemId = scope:Computed(function(use)
        return (use(equipped) or {})[use(selectedSlotId)]
    end)
    local assetType = scope:KeyOf(selectedSlot, "AssetType")
    local itemIds = scope:AssetCollection({
        Inventory = inventory,
        SlotId = selectedSlotId,
        EquippedId = equippedItemId,
        Filters = filters,
        SearchText = searchText
    })
    -- Different asset families have different filter options.
    scope:Observer(assetType):onChange(function()
        filters:set({})
    end)

    local selectedItem = scope:Computed(function(use)
        return (use(inventory) or {})[use(selectedItemId)]
    end)
    local selectionPreview = scope:SelectionPreview({
        Slots = slots,
        Inventory = inventory,
        Equipped = equipped,
        SelectedSlot = selectedSlot,
        SelectedItemId = selectedItemId,
        AvatarModel = props.AvatarModel,
        Animation = props.Animation,
        OverheadData = props.OverheadData,
        Visible = visible
    })
    local previewMount = scope:Computed(function(use)
        local slot = use(selectedSlot)
        return if slot and slot.AssetType == "Mount" then use(selectedItem) else nil
    end)
    local previewEmote = scope:Computed(function(use)
        local slot = use(selectedSlot)
        return if slot and slot.AssetType == "Emote" then use(selectedItem) else nil
    end)
    local emoteStates = scope:EmoteProcessor({
        Asset = scope:KeyOf(previewEmote, "Asset"),
        Data = previewEmote
    })
    local previewAnimation = scope:Computed(function(use)
        return (use(previewEmote) and use(emoteStates.Animation)) or use(selectionPreview.Animation)
    end)
    local canEquip = scope:Computed(function(use)
        return Collection.CanEquip(
            use(inventory) or {},
            use(equipped) or {},
            use(selectedSlotId),
            use(selectedItemId),
            use(props.Busy)
        )
    end)
    local isSelectedEquipped = scope:Computed(function(use)
        local selected = use(selectedItemId)
        return selected ~= nil and selected == use(equippedItemId)
    end)
    local canUnequip = scope:Computed(function(use)
        return use(isSelectedEquipped) and not use(props.Busy)
    end)

    -- Preview controls
    local yaw = scope:Value(0)
    local zoom = scope:Value(0)
    local pitch = scope:Value(CameraMath.DefaultPitch)

    -- Layout and entrance
    local hostSize = scope:Value(Vector2.new(1440, 900))
    local scaleReferenceSize = scope:Value(Vector2.new(100, 100))
    local gridSize = scope:Value(Vector2.zero)
    local deviceScale = scope:DeviceScale()
    -- Include any UI Labs ancestor scale when converting screen pixels to layout units.
    local effectiveScale = scope:Computed(function(use)
        return math.max(0.001, use(scaleReferenceSize).X / 100)
    end)
    local designSize = scope:Computed(function(use)
        return use(hostSize) / use(effectiveScale)
    end)
    -- InsetPadding returns screen pixels; this canvas owns its own scale.
    local function safePadding(direction: "Left" | "Right" | "Top" | "Bottom")
        local inset = scope:InsetPadding(direction)
        return scope:Computed(function(use)
            return UDim.new(0, use(inset).Offset / use(effectiveScale))
        end)
    end
    local paddingLeft = safePadding("Left")
    local paddingRight = safePadding("Right")
    local paddingTop = safePadding("Top")
    local paddingBottom = safePadding("Bottom")
    local hintSize = scope:Computed(function(use)
        local width = use(designSize).X - use(paddingLeft).Offset - use(paddingRight).Offset
        return UDim2.fromOffset(
            math.max(1, math.min(286, width - Parameters.PreviewLeft - Parameters.PreviewRight - 24)),
            0
        )
    end)
    -- Reserve the grid's insets, scrollbar and native trailing gap before sizing five
    -- columns.
    local inventorySlotSize = scope:Computed(function(use)
        local width = use(gridSize).X / use(effectiveScale)
        local availableWidth = width - Parameters.GridScrollBarWidth - Parameters.GridInset * 2
        return math.max(1, math.floor(availableWidth / Parameters.GridColumns) - Parameters.SlotGap)
    end)
    local inventorySlotDimensions = scope:Computed(function(use)
        local size = use(inventorySlotSize)
        return UDim2.fromOffset(size, size)
    end)
    local intro = scope:Intro(12, 1, nil, visible)
    local bodyPosition = scope:Lerp(UDim2.fromOffset(0, 18), UDim2.new(), intro)

    -- Callbacks
    local function reconcileSelection()
        local ids = peek(itemIds)
        if not table.find(ids, peek(selectedItemId)) then
            local equippedId = peek(equippedItemId)
            local equippedItem = (peek(inventory) or {})[equippedId]
            local unsupported = equippedItem and not equippedItem.SlotIds[peek(selectedSlotId)]
            selectedItemId:set(if unsupported or table.find(ids, equippedId) then equippedId else ids[1])
        end
        canvasPosition:set(Vector2.zero)
    end
    local function selectSlot(id)
        searchText:set("")
        selectedSlotId:set(id)
        selectedItemId:set((peek(equipped) or {})[id])
        reconcileSelection()
        emoteReplay:set(peek(emoteReplay) + 1)
    end
    local function reconcileSlots()
        local definitions = peek(slots) or {}
        local currentId = peek(selectedSlotId)
        for _, definition in definitions do
            if definition.Id == currentId then
                return
            end
        end
        selectSlot(definitions[1] and definitions[1].Id)
    end
    local function toggleSelected()
        if peek(canUnequip) then
            props.OnUnequip(peek(selectedSlotId))
        elseif peek(canEquip) then
            props.OnEquip(peek(selectedSlotId), peek(selectedItemId))
        end
    end
    local function resetCamera()
        local slot = peek(selectedSlot)
        yaw:set(if slot and slot.AccessorySubType == "Back" then 180 else 0)
        zoom:set(0)
        pitch:set(if slot and slot.AccessorySubType == "Hat" then CameraMath.MaxPitch else CameraMath.DefaultPitch)
    end
    scope:Observer(selectedSlotId):onChange(resetCamera)

    scope:Observer(slots):onBind(reconcileSlots)
    scope:Observer(itemIds):onBind(reconcileSelection)

    -- Native slot renderers retain their rarity frame, name and model presentation.
    local function renderInventoryItem(rowScope, index)
        local rowScope = innerScope(rowScope, Fusion, State, Components)
        local id = rowScope:KeyOf(itemIds, index)
        local item = rowScope:KeyOf(inventory, id)
        local isEquipped = rowScope:IsEqual(id, equippedItemId)
        local assetStates = rowScope:AssetDataProcessor({
            ID = rowScope:KeyOf(item, "NativeId"),
            Asset = rowScope:KeyOf(item, "Asset"),
            Data = item
        })
        -- The selected cosmetic slot owns this indicator; suppress unrelated unit/wheel
        -- equipment markers supplied by the generic asset processor.
        assetStates.Equipped = false

        return rowScope:Slot({
            Size = inventorySlotDimensions,
            ID = rowScope:KeyOf(item, "NativeId"),
            Asset = rowScope:KeyOf(item, "Asset"),
            Data = item,
            AssetStates = assetStates,
            DisplayType = "Labeled",
            Selected = rowScope:IsEqual(id, selectedItemId),
            Outlined = rowScope:IsEqual(id, selectedItemId),
            Header = "",
            Interactable = rowScope:IsValid(item),

            Content = rowScope:Icon_26px({
                Name = "EquippedIndicator",
                Position = UDim2.fromScale(0.95, 0.05),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Icon = Images.Icons_26px.Check,
                ImageGradient = Colors.Gradients.Green,
                Visible = isEquipped,
                ZIndex = 7
            }),

            [OnEvent("Activated")] = function()
                if peek(selectedItemId) == peek(id) then
                    emoteReplay:set(peek(emoteReplay) + 1)
                else
                    selectedItemId:set(peek(id))
                end
            end
        })
    end

    return scope:New "Frame" {
        Name = "AvatarEditor",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = visible,
        Parent = props.Parent,
        Active = true,

        [Out("AbsoluteSize")] = hostSize,

        [Children] = scope:New "Frame" {
            Name = "Canvas",
            Size = scope:Computed(function(use)
                local inverseScale = 1 / math.max(0.001, use(deviceScale))
                return UDim2.fromScale(inverseScale, inverseScale)
            end),
            BackgroundTransparency = 1,

            [Children] = {
                scope:New "UIScale" {
                    Scale = deviceScale
                },
                scope:New "Frame" {
                    Name = "ScaleReference",
                    Size = UDim2.fromOffset(100, 100),
                    BackgroundTransparency = 1,
                    Visible = false,

                    [Out("AbsoluteSize")] = scaleReferenceSize
                },
                Vignette = scope:New "ImageLabel" {
                    Name = "Vignette",
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    Image = Images.VignetteOverlay,
                    ImageColor3 = Colors.Black,
                    ImageTransparency = 0.15,
                    ZIndex = 1
                },
                SafeArea = scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    ZIndex = 5,

                    [Children] = {
                        scope:New "UIPadding" {
                            PaddingLeft = paddingLeft,
                            PaddingRight = paddingRight,
                            PaddingTop = paddingTop,
                            PaddingBottom = paddingBottom
                        },
                        Scene = scope:Scene({
                            Position = UDim2.fromOffset(Parameters.PreviewLeft, 100),
                            -- Fixed panel widths leave extra horizontal space for the
                            -- avatar.
                            Size = UDim2.new(1, -Parameters.PreviewLeft - Parameters.PreviewRight, 1, -220),
                            AvatarModel = selectionPreview.Model,
                            Appearance = selectionPreview.Appearance,
                            PreviewReady = selectionPreview.Ready,
                            SelectedSlot = selectedSlot,
                            SelectedItem = selectedItem,
                            Mount = previewMount,
                            SceneryModel = props.SceneryModel,
                            Animation = previewAnimation,
                            Emote = previewEmote,
                            EmoteAssets = emoteStates.PreviewAssets,
                            EmoteReplay = emoteReplay,
                            EmoteExtraData = props.EmoteExtraData,
                            Visible = visible,
                            Yaw = yaw,
                            Zoom = zoom,
                            Pitch = pitch,
                            DesignScale = effectiveScale,
                            OverheadData = selectionPreview.OverheadData,
                            PlayerName = props.PlayerName,
                            Username = props.Username,
                            PreviewPlayer = props.PreviewPlayer
                        }),
                        Interface = scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            Position = bodyPosition,
                            BackgroundTransparency = 1,
                            ZIndex = 5,

                            [Children] = {
                                Header = scope:MenuHeader({
                                    Position = UDim2.fromOffset(88, 88),
                                    Text = "Avatar Editor",
                                    Icon = Images.MenuIcons.Profile,
                                    Gradient = Parameters.Gradient,
                                    ZIndex = 30
                                }),
                                Close = scope:CloseButton({
                                    Position = UDim2.new(1, -28, 0, 38),
                                    AnchorPoint = Vector2.new(1, 0),
                                    Size = UDim2.fromOffset(52, 52),
                                    ZIndex = 30,

                                    [OnEvent("Activated")] = props.OnClose
                                }),
                                Equipment = scope:EquipmentPanel({
                                    Position = UDim2.fromOffset(28, 188),
                                    Size = UDim2.new(0, 382, 1, -224),
                                    Slots = slots,
                                    Inventory = inventory,
                                    Equipped = equipped,
                                    SelectedSlotId = selectedSlotId,
                                    Gradient = Parameters.Gradient,
                                    OnSelectSlot = selectSlot
                                }),
                                CameraControls = scope:Block({
                                    Name = "CameraControls",
                                    Position = UDim2.new(1, -Parameters.CollectionWidth - 28 - 32 - 48, 1, -280),
                                    Size = UDim2.fromOffset(48, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Padding = UDim.new(0, 10),

                                    [Children] = scope:ForPairs({
                                        {
                                            Name = "ZoomIn",
                                            Text = "+",
                                            Action = function()
                                                zoom:set(math.clamp(peek(zoom) + 0.15, 0, 1))
                                            end
                                        },
                                        {
                                            Name = "ZoomOut",
                                            Text = "−",
                                            Action = function()
                                                zoom:set(math.clamp(peek(zoom) - 0.15, 0, 1))
                                            end
                                        },
                                        {
                                            Name = "ResetView",
                                            BuilderIcon = "arrow-spin-clockwise",
                                            Tooltip = "Reset view",
                                            Action = resetCamera
                                        }
                                    }, function(
                                        use,
                                        scope: typeof(scope),
                                        index,
                                        control
                                    )
                                        return index,
                                            scope:PrimaryButton({
                                                Name = control.Name,
                                                Size = UDim2.fromOffset(48, 48),
                                                Text = control.Text,
                                                Icon = control.Icon,
                                                IconMirrorXAxis = control.Mirror,
                                                IconMirrorYAxis = control.MirrorY,
                                                TextSize = 26,
                                                Gradient = Colors.Gradients.Grey,
                                                LayoutOrder = index,
                                                PaddingLeft = UDim.new(0, 2),
                                                PaddingRight = UDim.new(0, 2),

                                                Content = if control.BuilderIcon
                                                    then scope:BuilderIcon({
                                                        Name = "ResetIcon",
                                                        Size = UDim2.fromOffset(28, 28),
                                                        Icon = control.BuilderIcon,
                                                        StrokeThickness = 2
                                                    })
                                                    else nil,

                                                [Keys.Tooltip] = control.Tooltip,
                                                [OnEvent("Activated")] = control.Action
                                            })
                                    end)
                                }),
                                Identity = scope:ThemedBlock({
                                    Name = "PreviewHint",
                                    Visible = scope:IsEqual(zoom, 0),
                                    Position = UDim2.new(
                                        0.5,
                                        (Parameters.PreviewLeft - Parameters.PreviewRight) / 2,
                                        1,
                                        -36
                                    ),
                                    AnchorPoint = Vector2.new(0.5, 1),
                                    Size = hintSize,
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Theme = "Black",
                                    BackgroundTransparency = 0.15,
                                    Padding = UDim.new(0, 3),

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 12),
                                            PaddingBottom = UDim.new(0, 12),
                                            PaddingLeft = UDim.new(0, 12),
                                            PaddingRight = UDim.new(0, 12)
                                        },
                                        scope:StyledTextLabel({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = "Drag to rotate • Scroll or pinch to zoom",
                                            TextSize = 20,
                                            FontFace = Parameters.BodyFont,
                                            TextColor3 = Parameters.MetaColor,
                                            TextWrapped = true,
                                            LayoutOrder = 3
                                        })
                                    }
                                }),
                                Collection = scope:ThemedBlock({
                                    Name = "Collection",
                                    Position = UDim2.new(1, -28, 0, 132),
                                    AnchorPoint = Vector2.new(1, 0),
                                    Size = UDim2.new(0, Parameters.CollectionWidth, 1, -168),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    Theme = "FutureGray",
                                    Padding = UDim.new(0, 14),

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 20),
                                            PaddingBottom = UDim.new(0, 20),
                                            PaddingLeft = UDim.new(0, 20),
                                            PaddingRight = UDim.new(0, 20)
                                        },
                                        scope:Block({
                                            Name = "CollectionHeading",
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            LayoutOrder = 1,

                                            [Children] = {
                                                scope:StyledTextLabel({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    Text = scope:KeyOf(selectedSlot, "Label"),
                                                    TextSize = 28,
                                                    TextXAlignment = Enum.TextXAlignment.Left,
                                                    LayoutOrder = 1
                                                }),
                                                scope:StyledTextLabel({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    Text = scope:KeyOf(selectedSlot, "Description"),
                                                    TextSize = 20,
                                                    FontFace = Parameters.BodyFont,
                                                    TextColor3 = Parameters.MetaColor,
                                                    TextWrapped = true,
                                                    TextXAlignment = Enum.TextXAlignment.Left,
                                                    LayoutOrder = 2
                                                })
                                            }
                                        }),
                                        scope:Block({
                                            Name = "SearchAndFilters",
                                            Size = UDim2.new(1, 0, 0, 44),
                                            AutomaticSize = Enum.AutomaticSize.None,
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            Padding = UDim.new(0, 12),
                                            LayoutOrder = 2,

                                            [Children] = {
                                                scope:TextBox({
                                                    Size = UDim2.new(1, -172, 1, 0),
                                                    Text = searchText,
                                                    PlaceholderText = "Search cosmetics...",
                                                    TextSize = 20,
                                                    Icon = Images.Icons_26px.Search,
                                                    LayoutOrder = 1
                                                }),
                                                scope:FilterButton({
                                                    Name = "Filters",
                                                    Size = UDim2.fromOffset(160, 44),
                                                    Filters = filters,
                                                    FilterType = "AvatarCosmetics",
                                                    DisableSorters = false,
                                                    CosmeticInventory = inventory,
                                                    CosmeticSlotId = selectedSlotId,
                                                    CosmeticAssetType = assetType,
                                                    Gradient = Parameters.Gradient,
                                                    LayoutOrder = 2
                                                })
                                            }
                                        }),
                                        scope:New "Frame" {
                                            Name = "GridRegion",
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundTransparency = 1,
                                            LayoutOrder = 3,

                                            [Out("AbsoluteSize")] = gridSize,

                                            [Children] = {
                                                scope:New "UIFlexItem" {
                                                    FlexMode = Enum.UIFlexMode.Fill
                                                },
                                                scope:ThemedBlock({
                                                    Name = "GridBacking",
                                                    Size = UDim2.fromScale(1, 1),
                                                    AutomaticSize = Enum.AutomaticSize.None,
                                                    Theme = "Black",
                                                    BackgroundTransparency = Parameters.GridBackgroundTransparency,
                                                    StrokeTransparency = 1,
                                                    ZIndex = 0
                                                }),
                                                scope:VirtualGrid({
                                                    Size = UDim2.fromScale(1, 1),
                                                    ItemWidth = inventorySlotSize,
                                                    ItemHeight = inventorySlotSize,
                                                    ItemPadding = Parameters.SlotGap,
                                                    ItemCount = scope:Length(itemIds),
                                                    UIScale = effectiveScale,
                                                    CanvasPosition = canvasPosition,
                                                    ScrollBarThickness = scope:Computed(function(use)
                                                        return Parameters.GridScrollBarWidth * use(effectiveScale)
                                                    end),
                                                    ScrollBarImageColor3 = Color3.fromRGB(90, 188, 239),
                                                    BackgroundTransparency = 1,
                                                    ClipsDescendants = true,
                                                    RecycleCacheCount = 8,
                                                    RenderItem = renderInventoryItem,

                                                    [Children] = scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 10),
                                                        PaddingBottom = UDim.new(0, 10),
                                                        PaddingLeft = UDim.new(0, Parameters.GridInset),
                                                        PaddingRight = UDim.new(0, Parameters.GridInset)
                                                    }
                                                }),
                                                scope:Block({
                                                    Size = UDim2.fromScale(1, 0),
                                                    Position = UDim2.fromScale(0.5, 0.5),
                                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    Visible = scope:IsEqual(scope:Length(itemIds), 0),
                                                    Padding = UDim.new(0, 6),

                                                    [Children] = {
                                                        scope:StyledTextLabel({
                                                            Size = UDim2.fromScale(1, 0),
                                                            AutomaticSize = Enum.AutomaticSize.Y,
                                                            Text = scope:Computed(function(use)
                                                                local slot = use(selectedSlot)
                                                                if
                                                                    slot
                                                                    and slot.CosmeticType
                                                                    and use(cosmetics.Loading)
                                                                then
                                                                    return "Loading Cosmetics…"
                                                                end
                                                                return if use(searchText) == ""
                                                                    then "No Cosmetics Yet"
                                                                    else "No Matches"
                                                            end),
                                                            TextSize = 22,
                                                            LayoutOrder = 1
                                                        }),
                                                        scope:StyledTextLabel({
                                                            Size = UDim2.fromScale(1, 0),
                                                            AutomaticSize = Enum.AutomaticSize.Y,
                                                            Text = "Choose another slot or try a different search.",
                                                            TextSize = 20,
                                                            FontFace = Parameters.BodyFont,
                                                            TextColor3 = Parameters.MetaColor,
                                                            TextWrapped = true,
                                                            LayoutOrder = 2
                                                        })
                                                    }
                                                })
                                            }
                                        },
                                        scope:ThemedBlock({
                                            Name = "SelectionDetails",
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Theme = "Black",
                                            BackgroundTransparency = 0,
                                            Padding = UDim.new(0, 3),
                                            LayoutOrder = 4,

                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingTop = UDim.new(0, 12),
                                                    PaddingBottom = UDim.new(0, 12),
                                                    PaddingLeft = UDim.new(0, 12),
                                                    PaddingRight = UDim.new(0, 12)
                                                },
                                                scope:StyledTextLabel({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    Text = scope:Computed(function(use)
                                                        local item = use(selectedItem)
                                                        return item and (item.DisplayName or item.Asset)
                                                            or "Choose a cosmetic"
                                                    end),
                                                    TextSize = 22,
                                                    TextWrapped = true,
                                                    TextXAlignment = Enum.TextXAlignment.Left,
                                                    LayoutOrder = 1
                                                }),
                                                scope:StyledTextLabel({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    Text = scope:Computed(function(use)
                                                        local item = use(selectedItem)
                                                        return item and item.Description
                                                            or "Select an owned item to equip it."
                                                    end),
                                                    TextSize = 20,
                                                    FontFace = Parameters.BodyFont,
                                                    TextColor3 = Parameters.MetaColor,
                                                    TextWrapped = true,
                                                    TextXAlignment = Enum.TextXAlignment.Left,
                                                    LayoutOrder = 2
                                                })
                                            }
                                        }),
                                        scope:PrimaryButton({
                                            Name = "Equip",
                                            Size = UDim2.new(1, 0, 0, 48),
                                            Text = scope:Computed(function(use)
                                                if use(props.Busy) then
                                                    return "Updating..."
                                                end
                                                return if use(isSelectedEquipped) then "Unequip" else "Equip"
                                            end),
                                            TextSize = 22,
                                            Gradient = scope:Computed(function(use)
                                                return if use(isSelectedEquipped)
                                                    then Colors.Gradients.Red
                                                    else Colors.Gradients.Green
                                            end),
                                            Disabled = scope:Computed(function(use)
                                                return not use(canEquip) and not use(canUnequip)
                                            end),
                                            LayoutOrder = 5,

                                            [OnEvent("Activated")] = toggleSelected
                                        }),
                                        scope:StyledTextLabel({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = scope:Computed(function(use)
                                                local status = use(props.Status)
                                                return if status and status ~= ""
                                                    then status
                                                    else tostring(#use(itemIds))
                                                        .. " owned • Changes apply immediately"
                                            end),
                                            TextSize = 22,
                                            FontFace = Parameters.BodyFont,
                                            TextColor3 = Parameters.MetaColor,
                                            TextWrapped = true,
                                            TextXAlignment = Enum.TextXAlignment.Left,
                                            LayoutOrder = 6
                                        })
                                    }
                                })
                            }
                        }
                    }
                }
            }
        }
    }
end
