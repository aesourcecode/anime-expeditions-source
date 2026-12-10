local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local assetTypes = scope:Computed(function(use, scope: typeof(scope))
        local assets = Dependencies.Information.Assets
        local output = {}

        for assetName, assetInfo in assets do
            if not table.find(output, assetInfo.Type) then
                table.insert(output, assetInfo.Type)
            end
        end
        return output
    end)
    local updates = scope:Computed(function(use, scope: typeof(scope))
        local assets = Dependencies.Information.Assets
        local updateArray, displayNames = {}, {}

        for assetName, assetInfo in assets do
            if not table.find(updateArray, assetInfo.Update) then
                table.insert(updateArray, assetInfo.Update)
            end
        end
        table.sort(updateArray)

        for index, update in updateArray do
            displayNames[update] = `Update {update}`
        end
        return {
            Array = updateArray,
            DisplayNames = displayNames
        }
    end)

    return {
        AssetType = {
            DisplayName = "Asset Type",
            Values = assetTypes,
            DisplayNames = Constants.AssetTypeDisplayNames,
            MaxSelections = math.huge,
            LayoutOrder = 1
        },
        Update = {
            DisplayName = "Update",
            Values = scope:KeyOf(updates, "Array"),
            DisplayNames = scope:KeyOf(updates, "DisplayNames"),
            MaxSelections = math.huge,
            LayoutOrder = 2
        }
    }
end
