local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)

local Components = {
    AssetCount = require(Package.Components.Processors.Asset.AssetCount)
}

export type Properties = {
    Recipe: Fusion.UsedAs<any>,
    ConfigAssets: Fusion.UsedAs<{ [string]: string }>?,
    Assets: Fusion.UsedAs<any>?,
    AssetCounts: Fusion.UsedAs<{ [string]: number }>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = Fusion.innerScope(scope, Fusion, State, Components)
    local requirements = scope:Computed(function(use, scope: typeof(scope))
        local recipe = use(props.Recipe)
        local assets = use(props.Assets or Dependencies.Assets) or {}
        local configured = use(props.ConfigAssets) or {}
        local output, byAsset = {}, {}
        for _, requirement in recipe and recipe.Requirements or {} do
            local asset = requirement.Asset
            local amount = requirement.Amount or 1
            if not asset or amount <= 0 then
                continue
            end
            if byAsset[asset] then
                byAsset[asset].Amount += amount
                continue
            end
            local key = asset
            for _, role in { "Edward", "Alphonse", "EdwardItem", "AlphonseItem" } do
                if configured[role] == asset then
                    key = role
                    break
                end
            end
            local info = assets[asset] or (not props.Assets and Dependencies.Information.Assets[asset])
            local entry = {
                Asset = asset,
                Amount = amount,
                Label = if info then info.DisplayName or asset else asset,
                Key = key,
                Available = info ~= nil and info ~= false,
                ModelAsset = asset,
                Count = if props.AssetCounts
                    then scope:TKeyOf(props.AssetCounts, { asset }, 0)
                    else scope:AssetCount({ Asset = asset })
            }
            byAsset[asset] = entry
            table.insert(output, entry)
        end
        return output
    end)
    return {
        Requirements = requirements,
        OwnedRequirements = scope:Computed(function(use)
            local count = 0
            for _, entry in use(requirements) do
                if (use(entry.Count) or 0) >= entry.Amount then
                    count += 1
                end
            end
            return count
        end)
    }
end
