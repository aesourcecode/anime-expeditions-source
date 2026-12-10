local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local AssetInfo = require(Package.Components.Processors.Asset.AssetInfo)
local Components = {
    AssetInfo = require(Package.Components.Processors.Asset.AssetInfo)
}
type Properties = {
    AssetStates: AssetInfo.State?,
    Asset: Fusion.UsedAs<string>?,
    Locked: Fusion.UsedAs<boolean>?,
    Equipped: Fusion.UsedAs<boolean>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local assetStates: AssetInfo.State = props.AssetStates or scope:AssetInfo(props.Asset)
    local assetTypeInfo = scope:KeyOf(Dependencies.Information.AssetTypes, assetStates.Type)

    local isStackable = scope:KeyOf(assetTypeInfo, "Stackable")
    local inventoryDatakey = scope:KeyOf(assetTypeInfo, "DataKey")
    local inventoryData = scope:KeyOf(Dependencies, inventoryDatakey)
    local stackedAmount = scope:KeyOf(inventoryData, assetStates.Asset, "Amount")

    local isLockedAllowed = scope:Fallback(props.Locked, true)
    local isEquippedAllowed = scope:Fallback(props.Equipped, true)

    return scope:Computed(function(use, scope: typeof(scope))
        if use(isStackable) then
            -- Assets with non-unqiue IDs (Items, Emotes, etc)
            return use(stackedAmount) or 0
        else
            -- Assets with unique IDs (Units, Skins, etc)
            local asset = use(assetStates.Asset)
            local inventoryData = use(inventoryData) or {}
            local isEquippedAllowed = use(isEquippedAllowed)
            local isLockedAllowed = use(isLockedAllowed)
            local count = 0

            for id, data in inventoryData do
                local entry = use(data) or {}
                if id ~= asset and entry.Asset ~= asset then
                    continue
                end
                if not isLockedAllowed and entry.Locked then
                    continue
                end
                if not isEquippedAllowed and entry.Equipped then
                    continue
                end

                local amount = entry.Amount or 1
                count += amount
            end
            return count
        end
    end)
end
