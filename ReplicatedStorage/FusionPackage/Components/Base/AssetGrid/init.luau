local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    DraggableSlot = require(Package.Components.Base.Slot.Draggable),
    VirtualGrid = require(Package.Components.Base.VirtualGrid),
    AssetSorter = require(Package.Components.Processors.Sorters.Assets),
    AssetFilter = require(Package.Components.Processors.Filters.Assets),
    AssetSearcher = require(Package.Components.Processors.Searchers.Assets),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    AssetTooltip = require(Package.Components.Tooltips.AssetTooltip)
}

export type Properties = {
    Assets: Fusion.UsedAs<{ [string]: { Asset: string, Data: {}? } }>?,
    AssetType: Fusion.UsedAs<string>?,
    InventoryData: Fusion.UsedAs<{}>?,
    Selection: Fusion.Value<string>?,
    SelectedIDs: Fusion.Value<{ [string]: true }>?,
    SellingIDs: Fusion.Value<{ [string]: true }>?,
    DisabledIDs: Fusion.UsedAs<{ [string]: true }>?,

    Filters: Fusion.UsedAs<{}>?,
    Sorter: Fusion.Value<string>?,
    SearchText: Fusion.UsedAs<string>?,

    Gradient: Fusion.UsedAs<ColorSequence>?,
    DisplayType: Fusion.UsedAs<string>?,
    Header: Fusion.UsedAs<string>?,
    SlotSize: Fusion.UsedAs<number>?,
    SlotInputs: Fusion.UsedAs<{
        MouseLeftButton: { [string]: any },
        [string]: { [string]: any }
    }>?,
    DisableAutoSelection: boolean?,
    DisableSelection: boolean?,
    DisableUnselected: boolean?,
    Reversed: boolean?,
    DragID: string?,
    DraggingEnabled: Fusion.UsedAs<boolean>?,
    DragSelectionEnabled: Fusion.UsedAs<boolean>?,

    SlotContentConstructor: ((scope: Fusion.Scope<any>, assetStates: AssetDataProcessor.State) -> any)?,
    OnSlotActivated: ((assetStates: AssetDataProcessor.State, slotIndex: number) -> ())?,
    OnSlotRightClick: ((assetStates: AssetDataProcessor.State, slotIndex: number) -> ())?,
    OnSlotDragSelected: ((assetStates: AssetDataProcessor.State, isSelected: boolean) -> ())?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    DisplayType = "Inventory",
    ItemPadding = 10,
    ScrollBarThickness = 10,
    RecycleCacheCount = 10,
    RenderAheadRows = 1,
    MaxItemsPerFrame = 4,
    BuildBudgetMs = 4,
    ClipsDescendants = true,
    DisableUnselected = false
}

local function isIDAllowed(assetId: string, blacklistedIDs: {}?, whitelistedIDs: {}?): boolean
    if blacklistedIDs and blacklistedIDs[assetId] then
        return false
    end
    if whitelistedIDs and next(whitelistedIDs) ~= nil and not whitelistedIDs[assetId] then
        return false
    end
    return true
end
local function getRarity(assetType: string, assetIds: { string }, rarity: string): { string }
    local playerData = peek(Dependencies.PlayerData)
    local typeInfo = Dependencies.Information.AssetTypes[assetType]
    local inventoryData = peek(playerData[typeInfo.DataKey])
    local output = {}

    for _, assetId in assetIds do
        local assetData = peek(inventoryData[assetId]) or {}
        local assetRarity = Dependencies.Information:GetAssetRarity(assetData.Asset)
        if assetRarity == rarity then
            table.insert(output, assetId)
        end
    end
    return output
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local searchText = props.SearchText or scope:Value("")
    local hoveringAssetID = scope:Value()
    local selectedAssetID = props.Selection or scope:Value()
    local hasSelections = scope:IsValid(props.SelectedIDs)

    local dataKey = scope:KeyOf(Dependencies.Information.AssetTypes, props.AssetType, "DataKey")
    local inventoryData = scope:Fallback(props.InventoryData, scope:KeyOf(Dependencies, dataKey))
    local assets = scope:Fallback(props.Assets, inventoryData)

    local filters = scope:Merge(props.Filters, {
        EquippingUnit = props.EquippingUnit,
        EquippingUnitID = props.EquippingUnitID,
        EquippingSlotIndex = props.EquippingSlotIndex
    })
    local filteredAssets = scope:AssetFilter({
        Assets = assets,
        Filters = filters
    })
    local disabledAssets = scope:Fallback(
        props.DisabledIDs,
        scope:Computed(function(use, scope: typeof(scope))
            local equippingUnit = use(props.EquippingUnit)
            if not equippingUnit then
                return
            end

            local assets = use(filteredAssets) or {}
            local output = {}

            for assetId, assetData in assets do
                local assetData = use(assetData) or {}
                local assetName = assetData.Asset or assetId
                local assetInfo = Dependencies.Information:GetAsset(assetName) or {}
                local requiredUnit = assetInfo.Unit
                if requiredUnit and not Dependencies.Information:IsUnitAllowed(requiredUnit, equippingUnit) then
                    output[assetId] = true
                end
            end
            return output
        end)
    )

    local searchedAssets = scope:AssetSearcher({
        Assets = filteredAssets,
        Text = searchText
    })
    local sortedAssetIds = scope:AssetSorter({
        Assets = searchedAssets,
        Sorter = scope:Fallback(
            props.Sorter,
            scope:KeyOf(props.Filters, "SortBy"),
            scope:Switch(props.AssetType)({
                Equipment = "Equipment"
            })
        ),
        InventoryData = inventoryData,
        Reversed = props.Reversed,
        Parameters = scope:Computed(function(use, scope: typeof(scope))
            local filters = use(props.Filters) or {}
            return {
                EquippingUnit = props.EquippingUnit or filters.EquippingUnit,
                EquippingUnitID = props.EquippingUnitID or filters.EquippingUnitID,
                EquipmentStat = filters.EquipmentStat
            }
        end)
    })
    local selectedAssetData = scope:KeyOf(filteredAssets, selectedAssetID)

    -- The complete item count controls scrolling. VirtualGrid budgets card construction
    -- independently, so the canvas does not grow while opening.
    local assetCount = scope:Length(sortedAssetIds)

    -- Dragging
    local dragIndex, oldDragIndex = scope:Value(), 0
    local initialCache, dragCache = {}, {}

    local function onSlotDragSelected(endIndex: number)
        local dragIndex: number = peek(dragIndex)
        if not dragIndex then
            return
        end

        local min, max = math.min(endIndex, dragIndex), math.max(endIndex, dragIndex)
        local updateMin, updateMax = math.min(oldDragIndex, min), math.max(oldDragIndex, max)
        local sortedAssetIds = peek(sortedAssetIds)
        local assets = peek(filteredAssets)

        for index = updateMin, updateMax do
            local assetId = sortedAssetIds[index]
            local assetData = peek(assets[assetId])
            local isSelecting = index >= min and index <= max
            local newValue = if isSelecting then not initialCache[assetId] else initialCache[assetId]

            if dragCache[assetId] ~= newValue then
                dragCache[assetId] = newValue
                props.OnSlotDragSelected(assetId, assetData, newValue)
            end
        end
        oldDragIndex = endIndex
    end
    scope:Observer(dragIndex):onChange(function()
        oldDragIndex = peek(dragIndex)
        dragCache = table.clone(peek(props.SelectedIDs) or {})
        initialCache = table.clone(peek(props.SelectedIDs) or {})
    end)

    -- Unequip selected asset if deleted
    local lastSelectedIndex = 1

    if not peek(props.DisableAutoSelection) and not peek(props.DisableSelection) then
        local function resetSelection()
            task.defer(function()
                local assetIds = peek(sortedAssetIds)
                local assetId = assetIds[lastSelectedIndex] or assetIds[#assetIds]
                selectedAssetID:set(assetId)
            end)
        end

        scope:Observer(selectedAssetData):onChange(function()
            if peek(selectedAssetData) then
                return
            end
            resetSelection()
        end)
        scope:Observer(dataKey):onChange(resetSelection)

        if not peek(props.Selection) then
            resetSelection()
        end
    end

    -- Styling
    local slotSize = props.SlotSize or 118
    local gradient = props.Gradient or Colors.Gradients.SolidWhite

    local size = scope:Computed(function(use, scope: typeof(scope))
        local slotSize = use(slotSize)
        return UDim2.fromOffset(slotSize, slotSize)
    end)

    -- Tooltip
    local hoveringData = scope:KeyOf(filteredAssets, hoveringAssetID)
    local isTooltipVisible = scope:IsValid(hoveringData)

    local tooltip = scope:AssetTooltip({
        Asset = scope:Fallback(scope:KeyOf(hoveringData, "Asset"), hoveringAssetID),
        Data = hoveringData,
        Visible = isTooltipVisible
    })

    -- External Actions
    if props.SelectedIDs then
        scope:BindAction(`GetAssetIDs{props.SelectedIDs}`, function()
            return peek(sortedAssetIds)
        end)
    end

    return scope:VirtualGrid(Utils.merge(props, {
        ItemHeight = slotSize,
        ItemWidth = slotSize,
        ItemCount = assetCount,
        ScrollBarImageColor3 = scope:KeyOf(gradient, "Keypoints", 1, "Value"),

        RenderItem = function(scope: Fusion.Scope, index: Fusion.Value<number>)
            local scope = innerScope(scope, Fusion, State, Components)

            -- States
            local assetID = scope:KeyOf(sortedAssetIds, index)
            local assetData = scope:KeyOf(filteredAssets, assetID)
            local isFilled = scope:IsValid(assetData)

            local assetStates = scope:AssetDataProcessor({
                ID = assetID,
                Data = assetData
            })
            local inputs = scope:Computed(function(use, scope: typeof(scope))
                local slotInputs = use(props.SlotInputs) or {}
                if typeof(slotInputs) == "function" then
                    local success, result = pcall(slotInputs, use, assetStates)
                    if success then
                        return result
                    else
                        warn(result)
                    end
                end
                return slotInputs
            end)

            local isSelected = scope:Computed(function(use, scope: typeof(scope))
                if not use(isFilled) then
                    return false
                end

                local selectedAssetID = use(selectedAssetID)
                return selectedAssetID and selectedAssetID == use(assetID)
            end)
            local isOutlined = scope:Switch(hasSelections)({
                [false] = isSelected,
                [true] = scope:IsValid(scope:KeyOf(props.SelectedIDs, assetID))
            })

            -- Hover
            local button = scope:Value()

            -- Drag
            if props.OnSlotDragSelected then
                local dragInput = scope:DragInput({
                    GuiObject = button,
                    AllowDragOverSelf = true,
                    DragEnabled = props.DragSelectionEnabled,
                    DragOverEnabled = props.DragSelectionEnabled
                })

                local function onDraggingOver()
                    if peek(dragInput.Dragging) or peek(dragInput.DraggingOver) then
                        onSlotDragSelected(peek(index))
                    end
                end
                scope:Observer(dragInput.Dragging):onChange(onDraggingOver)
                scope:Observer(dragInput.DraggingOver):onChange(onDraggingOver)

                local function onDrag()
                    if peek(dragInput.Dragging) then
                        dragIndex:set(peek(index))
                    else
                        dragIndex:set(nil)
                    end
                end
                scope:Observer(dragInput.Dragging):onChange(onDrag)
            end

            -- Functions
            local function selectSlot()
                if peek(props.DisableSelection) then
                    return
                end

                local assetID = peek(assetID)
                selectedAssetID:set(peek(assetID))
                lastSelectedIndex = peek(index)
            end
            local function onSlotActivated()
                selectSlot()

                if props.OnSlotActivated then
                    props.OnSlotActivated(assetStates, peek(index))
                end
            end
            local function onSlotRightClick()
                selectSlot()

                if props.OnSlotRightClick then
                    props.OnSlotRightClick(assetStates, peek(index))
                end
            end

            local constructor = if props.DragID then Components.DraggableSlot else Components.Slot
            return button:set(constructor(scope, {
                Size = size,
                DragID = props.DragID,
                DragSource = "Inventory",
                FloatingDrag = props.DragID ~= nil,
                DraggingEnabled = props.DraggingEnabled,
                DropEnabled = false,
                ID = assetID,
                Asset = assetStates.Asset,
                Data = assetStates.Data,
                AssetStates = assetStates,
                SlotContent = scope:Computed(function(use, scope: typeof(scope))
                    local contentConstructor = use(props.SlotContentConstructor)
                    if contentConstructor then
                        return contentConstructor(scope, assetStates)
                    end
                end),
                Inputs = inputs,
                Header = props.Header,
                DisplayType = props.DisplayType,
                Selected = isSelected,
                Outlined = isOutlined,
                Selling = scope:KeyOf(props.SellingIDs, assetID),
                Disabled = scope:Or(
                    scope:KeyOf(disabledAssets, assetID),
                    scope:And(props.DisableUnselected, scope:Not(isOutlined))
                ),
                Interactable = isFilled,

                [Keys.Tooltip] = function(scope: Fusion.Scope)
                    hoveringAssetID:set(peek(assetID))
                    return tooltip
                end,
                [Keys.TooltipPosition] = Vector2.new(1, 0.5),

                [OnEvent("Activated")] = onSlotActivated,
                [OnEvent("MouseButton2Click")] = onSlotRightClick
            }))
        end
    }))
end
