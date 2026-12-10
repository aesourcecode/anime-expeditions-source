local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {}

type Properties = {
    ID: Fusion.UsedAs<string?>,
    Data: Fusion.UsedAs<{}>?,
    Asset: Fusion.UsedAs<string?>,
    AssetType: Fusion.UsedAs<string?>,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local dataKey = scope:KeyOf(Dependencies.Information.AssetTypes, props.AssetType, "DataKey")
    local data = scope:Fallback(props.Data, scope:KeyOf(Dependencies, dataKey, props.ID))
    local asset = scope:Fallback(props.Asset, scope:KeyOf(data, "Asset"))

    return scope:Computed(function(use, scope: typeof(scope))
        local asset = use(asset)
        local data = use(data) or {}
        return Dependencies.Information:GetAssetSellRewards(asset, data)
    end)
end
