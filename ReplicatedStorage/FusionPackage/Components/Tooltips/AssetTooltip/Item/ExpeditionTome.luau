local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local BaseTooltip = require(Package.Components.Tooltips.Base)
local ItemProcessor = require(Package.Components.Processors.Asset.Item)
local Components = {
    BaseTooltip = require(Package.Components.Tooltips.Base),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ItemProcessor = require(Package.Components.Processors.Asset.Item)
}

type Properties = BaseTooltip.Properties & {
    ItemStates: ItemProcessor.State?,
    AssetStates: AssetDataProcessor.State?,
    Asset: Fusion.UsedAs<string>,
    Data: Fusion.UsedAs<{}>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local itemStates: ItemProcessor.State = props.ItemStates or scope:ItemProcessor(props)
    local trait = scope:KeyOf(itemStates.Data, "Trait")

    -- Styling
    local intro = scope:Intro(12)

    return scope:BaseTooltip(Utils.merge(props, {
        Title = scope:Computed(function(use)
            local trait = use(trait) or "Trait"
            return `{trait} Tome`
        end),
        Subtitle = itemStates.DisplaySubType,
        SubtitleGradient = scope:ScrollingGradient({
            ColorSequence = itemStates.Gradient
        }),
        Description = scope:Computed(function(use)
            local description = use(itemStates.Description) or ""
            local trait = use(trait)
            if trait then
                return string.format(description, Utils.transparency(trait, 0))
            end
            return string.format(description, "tome's")
        end),
        Gradient = itemStates.Gradient,

        PreviewContent = scope:AssetIcon({
            Size = scope:Lerp(UDim2.fromOffset(60, 60), UDim2.fromOffset(100, 100), intro),
            AssetStates = itemStates,
            ImageTransparency = scope:Lerp(1, 0, intro),
            Shining = true,

            [Children] = scope:New "UIGradient" {
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0),
                    NumberSequenceKeypoint.new(0.4, 0),
                    NumberSequenceKeypoint.new(1, 1)
                }),
                Rotation = 90
            }
        })
    }))
end
