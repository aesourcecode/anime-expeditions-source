local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local searchFuzzy = require(script.Parent.searchFuzzy)
local Components = {}

type Properties = {
    Assets: Fusion.UsedAs<{}>,
    InventoryData: Fusion.UsedAs<{}>,
    Text: Fusion.UsedAs<string>,
    [any]: any
}

local function processor(assetId: string, assetData: {}?)
    local assetName = type(assetData) == "table" and assetData.Asset or assetId
    local assetInfo = Dependencies.Information:GetAsset(assetName)
    if not assetInfo then
        return
    end

    local displayName = assetInfo.DisplayName or assetName
    local names = {}

    -- To Split local subbedName = string.lower(string.gsub(assetName, "[()]", ""))
    local subbedDisplayName = string.lower(string.gsub(displayName, "[()]", ""))
    -- local toSplit = { [subbedName] = true, [subbedDisplayName] = true }
    local toSplit = { [subbedDisplayName] = true }

    -- Titles
    if assetInfo.TitleText then
        toSplit[string.lower(assetInfo.TitleText)] = true
    end

    for _, unitName in Dependencies.Information:GetAllowedUnits(assetInfo.Unit) do
        local unitInfo = Dependencies.Information:GetAsset(unitName)
        if unitInfo and unitInfo.DisplayName then
            local subbedDisplayName = string.lower(string.gsub(unitInfo.DisplayName, "[()]", ""))
            toSplit[subbedDisplayName] = true
        end
    end

    for value in toSplit do
        table.insert(names, value)

        local words = string.split(value, " ")
        if #words >= 1 then
            local combined = ""
            for index, word in words do
                table.insert(names, word)

                combined ..= words[index - 1] and " " .. word or word
                if not table.find(names, combined) then
                    table.insert(names, combined)
                end
            end
        end
    end
    return names
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local processedKeys = scope:Computed(function(use, scope: typeof(scope))
        local assets = use(props.Assets) or {}
        local inventoryData = use(props.InventoryData) or assets
        local output = {}
        -- Duplicate inventory IDs use the same search terms. Keep this cache inside the
        -- evaluation so metadata is read again whenever the index rebuilds.
        local namesByAsset = {}

        for key, value in inventoryData do
            local value = use(value)
            local assetName = type(value) == "table" and value.Asset or key
            local names = namesByAsset[assetName]
            if names == nil then
                names = processor(key, value) or false
                namesByAsset[assetName] = names
            end
            output[key] = if names then names else nil
        end
        return output
    end)

    return scope:Computed(function(use, scope: typeof(scope))
        local text = use(props.Text) or ""
        local assets = use(props.Assets) or {}
        -- Match searchFuzzy's empty-query behavior before evaluating the index.
        if text == "" then
            return assets
        end
        local processedKeys = use(processedKeys)
        return searchFuzzy(assets, text, processedKeys)
    end)
end
