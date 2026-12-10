local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local BaseTooltip = require(Package.Components.Tooltips.Base)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Block = require(Package.Components.Base.Block),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ThrottledModel = require(Package.Components.Base.ThrottledModel),
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
}

export type Properties = BaseTooltip.Properties & {
    AssetStates: AssetDataProcessor.State?,
    Asset: Fusion.UsedAs<string>?,
    Data: Fusion.UsedAs<{}>?,
    HidePreview: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local assetStates: AssetDataProcessor.State = props.AssetStates or scope:AssetDataProcessor(props)
    local tooltipType = scope:Value(peek(assetStates.Type))
    local typeConstructor = scope:ChildOf(script, tooltipType) -- Asset type constructor
    local subTypeConstructor = scope:ChildOf(typeConstructor, assetStates.SubType) -- Asset type constructor
    local assetConstructor = scope:ChildOf(typeConstructor, assetStates.Asset) -- Asset-specific constructor

    scope:Observer(assetStates.Type):onChange(function()
        local newType = peek(assetStates.Type)
        if newType then
            tooltipType:set(newType)
        end
    end)

    return scope:Computed(function(use, scope: typeof(scope))
        local tooltipConstructor = use(assetConstructor)
            or use(subTypeConstructor)
            or use(typeConstructor)
            or script:FindFirstChild("Default")
        if not tooltipConstructor then
            return
        end

        local success, result = pcall(require, tooltipConstructor)
        if not success then
            warn(result)
            return
        end

        local constructor = result
        local success, result = pcall(
            constructor,
            scope,
            Utils.merge(props, {
                AssetStates = assetStates
            })
        )
        if not success then
            warn(result)
            return
        end

        local content = result
        if props.OnContentConstructed then
            local success, result = pcall(props.OnContentConstructed, scope, content)
            if not success then
                warn(result)
            end
        end
        return content
    end)
end
