local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {}

export type Properties = {
    Stat: Fusion.UsedAs<string>
}

local AssetStatSuffixes = {
    "Chance",
    "Amount"
}

local function findStatAsset(statName: string): (string?, string?)
    if string.sub(statName, 1, 6) ~= "Asset_" then
        return
    end

    for _, suffix in AssetStatSuffixes do
        local length = string.len(suffix)

        if string.sub(statName, -length) == suffix then
            return string.sub(statName, 7, string.len(statName) - length), suffix
        end
    end
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return scope:Switch(props.Stat)(
        Constants.StatDisplayNames,
        scope:Computed(function(use, scope: typeof(scope))
            local stat = use(props.Stat)
            if not stat then
                return
            end

            local assetName, buffType = findStatAsset(stat)
            if assetName then
                local assetInfo = Actions.GetAssetInfo(assetName) or {}
                if buffType == "Amount" then
                    return assetInfo.DisplayName
                end
                return `{assetInfo.DisplayName} {buffType}`
            end
            return stat
        end)
    )
end
