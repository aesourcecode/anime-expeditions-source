local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local AssetInfoProcessor = require(Package.Components.Processors.Asset.AssetInfo)
local Components = {
    AssetInfo = require(Package.Components.Processors.Asset.AssetInfo),
    AssetSellRewards = require(Package.Components.Processors.Asset.AssetSellRewards),
    AssetEquipData = require(Package.Components.Processors.Asset.AssetEquipData),
    AssetCountProcessor = require(Package.Components.Processors.Asset.AssetCount)
}
export type Properties = {
    AssetInfo: AssetInfoProcessor.State?,
    AssetType: Fusion.UsedAs<string>?,
    ID: Fusion.UsedAs<string>?,
    Asset: Fusion.UsedAs<string>?,
    Data: Fusion.UsedAs<{}>?,
    PlayerData: Fusion.UsedAs<{}>?
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- debug.profilebegin("AssetDataProcessor")
    local assetId = scope:Fallback(props.ID, props.Asset)
    local dataKey = scope:KeyOf(Dependencies.Information.AssetTypes, props.AssetType, "DataKey")
    local playerData = scope:Fallback(props.PlayerData, Dependencies.PlayerData)
    local assetData = scope:Fallback(
        props.Data,
        scope:KeyOf(playerData, dataKey, assetId),
        scope:KeyOf(Dependencies, dataKey, assetId)
    )

    local assetName = scope:Fallback(props.Asset, scope:KeyOf(assetData, "Asset"), assetId)
    local assetInfo: AssetInfoProcessor.State = props.AssetInfo or scope:AssetInfo(assetName)

    local rarity = scope:Fallback(scope:KeyOf(assetData, "Rarity"), assetInfo.Rarity)
    local _assetType = scope:Fallback(props.AssetType, assetInfo.Type)
    local isFavorited = scope:KeyOf(assetData, "Favorited")
    local isLocked = scope:TKeyOf(assetData, { "ForceLocked" }, scope:TKeyOf(assetData, { "Locked" }))
    local isEquipped = scope:KeyOf(assetData, "Equipped")

    local ownedAmount = scope:AssetCountProcessor({ AssetStates = assetInfo })
    local receivableAmount = scope:Computed(function(use, scope: typeof(scope))
        local inventoryLimit = use(assetInfo.InventoryLimit) or math.huge
        local owned = use(ownedAmount) or 0
        return math.max(inventoryLimit - owned, 0)
    end)

    local state = Utils.merge(assetInfo, {
        ID = props.ID,
        DataKey = dataKey,
        Data = assetData,
        Asset = assetName,
        HasAsset = scope:IsFilled(assetInfo.Info),
        HasData = scope:IsFilled(assetData),

        Rarity = rarity,
        Gradient = scope:Switch(rarity)(Colors.Gradients, Colors.Gradients.White),

        Amount = scope:KeyOf(assetData, "Amount"),
        Shiny = scope:KeyOf(assetData, "Shiny"),
        ObtainedAt = scope:KeyOf(assetData, "ObtainedAt"),
        Favorited = scope:IsValid(isFavorited),
        Locked = scope:IsValid(isLocked),
        Equipped = scope:IsValid(isEquipped),
        SellRewards = scope:AssetSellRewards(props),

        Owned = scope:Or(assetInfo.Owned, scope:IsFilled(assetData)),
        OwnedAmount = ownedAmount,
        ReceivableAmount = receivableAmount,
        LimitReached = scope:IsEqual(receivableAmount, 0),

        PlayerData = playerData
    })
    local output = Utils.merge(state, scope:AssetEquipData(state))

    -- debug.profileend()
    return output
end

export type State = typeof(processor())
return processor
