local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    AssetFilter = require(Package.Components.Processors.Filters.Assets),
    AssetSearcher = require(Package.Components.Processors.Searchers.Assets),
    AssetSorter = require(Package.Components.Processors.Sorters.Assets)
}

export type Properties = {
    Inventory: Fusion.UsedAs<{}>,
    SlotId: Fusion.UsedAs<string?>,
    EquippedId: Fusion.UsedAs<string?>,
    Filters: Fusion.UsedAs<{}>,
    SearchText: Fusion.UsedAs<string>
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Limit native processing to owned assets compatible with the selected slot.
    local assets = scope:Computed(function(use)
        local inventory = use(props.Inventory) or {}
        local slotId = use(props.SlotId)
        local equippedId = use(props.EquippedId)
        local output = {}

        for id, item in inventory do
            if not item.SlotIds or not item.SlotIds[slotId] then
                continue
            end
            if item.Amount ~= nil and item.Amount <= 0 then
                continue
            end

            local data = table.clone(item)
            -- This editor's equipped status belongs to the selected cosmetic slot, rather
            -- than the unit team or another wheel position.
            data.Equipped = if id == equippedId then true else nil
            output[id] = data
        end
        return output
    end)

    -- Match AssetGrid's native filter → search → sort pipeline.
    local filteredAssets = scope:AssetFilter({
        Assets = assets,
        Filters = props.Filters
    })
    local searchedAssets = scope:AssetSearcher({
        Assets = filteredAssets,
        Text = props.SearchText
    })
    return scope:AssetSorter({
        Assets = searchedAssets,
        InventoryData = assets,
        Sorter = scope:KeyOf(props.Filters, "SortBy")
    })
end
