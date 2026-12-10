local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local ExpeditionPotions = Dependencies.Information.Expeditions.Potions or {}

local ItemProcessor = require(Package.Components.Processors.Asset.Item)
local ItemTooltip = require(Package.Components.Tooltips.AssetTooltip.Item)
local Components = {
    ItemTooltip = require(Package.Components.Tooltips.AssetTooltip.Item),
    ItemProcessor = require(Package.Components.Processors.Asset.Item)
}

type Properties = ItemTooltip.Properties & {}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local itemStates: ItemProcessor.State = props.ItemStates or scope:ItemProcessor(props)

    return scope:ItemTooltip(Utils.merge(props, {
        Description = scope:Computed(function(use)
            local description = use(itemStates.Description) or ""
            local assetName = use(itemStates.Asset)
            local potionConfig = ExpeditionPotions[assetName]
            if not potionConfig then
                return description
            end

            local formatArgs = {}
            for _, fieldName in potionConfig.FormatArgs do
                table.insert(formatArgs, potionConfig[fieldName])
            end
            return string.format(description, table.unpack(formatArgs))
        end)
    }))
end
