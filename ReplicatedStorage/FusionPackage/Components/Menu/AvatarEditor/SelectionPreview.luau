local Package = script:FindFirstAncestor("FusionPackage")

local Appearance = require(script.Parent.Appearance)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UnitCosmeticMounts = require(game:GetService("ReplicatedStorage").Shared.UnitCosmeticMounts)

local Components = {
    AssetModel = require(Package.Components.Processors.Asset.AssetModel)
}

export type SlotDefinition = {
    Id: string,
    Label: string,
    AssetType: string,
    Category: string?,
    Description: string?,
    Icon: string?,
    CosmeticType: string?,
    AccessorySubType: string?
}

export type Item = {
    Asset: string,
    NativeId: string?,
    AssetType: string?,
    Amount: number?,
    DisplayName: string?,
    Description: string?,
    RarityOrder: number?,
    SlotIds: { [string]: boolean },
    [any]: any
}

export type Properties = {
    Slots: Fusion.UsedAs<{ SlotDefinition }>,
    Inventory: Fusion.UsedAs<{ [string]: Item }>,
    Equipped: Fusion.UsedAs<{ [string]: string }>,
    SelectedSlot: Fusion.UsedAs<SlotDefinition?>,
    SelectedItemId: Fusion.UsedAs<string?>,
    AvatarModel: Fusion.UsedAs<Model?>,
    Animation: Fusion.UsedAs<Animation?>?,
    OverheadData: Fusion.UsedAs<{ [string]: any }>?,
    Visible: Fusion.UsedAs<boolean>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = Fusion.innerScope(scope, Fusion, State, Components)

    -- Resolve each slot separately. Inventory metadata and equip confirmation do not
    -- reload a model whose asset/variant has not changed.
    local requests = scope:Computed(function(use, scope: typeof(scope))
        local output = {}
        for _, slot in use(props.Slots) do
            local item = scope:Computed(function(use)
                local inventory = use(props.Inventory) or {}
                local equipped = use(props.Equipped) or {}
                local selectedSlot = use(props.SelectedSlot)
                local selected = inventory[use(props.SelectedItemId)]
                if selectedSlot and selectedSlot.Id == slot.Id and selected and selected.SlotIds[slot.Id] then
                    return selected
                end
                return inventory[equipped[slot.Id]]
            end)
            local key = scope:Computed(function(use)
                return if use(props.Visible) == false then nil else Appearance.AssetKey(use(item))
            end)
            local request = scope:Computed(function(use, scope: typeof(scope))
                if not use(key) or not (slot.CosmeticType or slot.AssetType == "Accessory") then
                    return nil
                end
                local current = Fusion.peek(item)
                local mount = if slot.CosmeticType == "Model" then UnitCosmeticMounts.GetPreviewItem(current) else nil
                local sourceItem = mount or current
                return scope:AssetModel(sourceItem.Asset, sourceItem)
            end)
            output[slot.Id] = { Slot = slot, Item = item, Key = key, Source = request }
        end
        return output
    end)

    local appearance = scope:Computed(function(use)
        local output = {}
        for slotId, entry in use(requests) do
            local slot = entry.Slot
            if slot.CosmeticType == "Animation" or not (slot.CosmeticType or slot.AssetType == "Accessory") then
                continue
            end
            local key = use(entry.Key)
            local source = use(use(entry.Source))
            if key and not source then
                -- Keep the displayed outfit until the entire next outfit is ready.
                return nil
            end
            local item = use(entry.Item)
            output[slotId] = {
                Key = key,
                Source = source,
                Slot = slot,
                Item = item,
                Mount = if slot.CosmeticType == "Model" then UnitCosmeticMounts.GetPreviewItem(item) else nil
            }
        end
        return output
    end)
    local animation = scope:Computed(function(use)
        for _, entry in use(requests) do
            if entry.Slot.CosmeticType == "Animation" and use(entry.Key) then
                local source = use(use(entry.Source))
                return source and Appearance.GetCosmeticIdle(source)
            end
        end
        return use(props.Animation) or Appearance.GetDefaultAnimation()
    end)
    local overheadData = scope:Computed(function(use)
        local data = use(props.OverheadData)
        for _, entry in use(requests) do
            if entry.Slot.AssetType == "Title" then
                local output = table.clone(data or {})
                output.TitleData = use(entry.Item)
                return output
            end
        end
        return data
    end)
    local ready = scope:Computed(function(use)
        if not use(appearance) then
            return false
        end
        for _, entry in use(requests) do
            if entry.Slot.CosmeticType == "Animation" and use(entry.Key) and not use(use(entry.Source)) then
                return false
            end
        end
        return true
    end)

    return {
        Model = props.AvatarModel,
        Appearance = appearance,
        Animation = animation,
        OverheadData = overheadData,
        Ready = ready
    }
end
