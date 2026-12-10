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

export type Properties = BaseTooltip.Properties & {
    ItemStates: ItemProcessor.State?,
    AssetStates: AssetDataProcessor.State?,
    Asset: Fusion.UsedAs<string>,
    Data: Fusion.UsedAs<{}>?,
    HidePreview: Fusion.UsedAs<boolean>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local itemStates: ItemProcessor.State = props.ItemStates or scope:ItemProcessor(props)
    local hasOwned = scope:IsValid(itemStates.OwnedAmount, "number")
    local isFoodItem = scope:IsEqual(itemStates.SubType, "Food")
    local isBattlepassExp = scope:IsEqual(itemStates.SubType, "BattlepassEXP")
    local isUnobtainable = scope:KeyOf(itemStates.Info, "Unobtainable")

    -- Styling
    local intro = scope:Intro(12)

    return scope:BaseTooltip(Utils.merge(props, {
        Title = props.Title or itemStates.Name,
        Subtitle = props.Subtitle or itemStates.DisplaySubType,
        SubtitleGradient = props.SubtitleGradient or scope:ScrollingGradient({
            ColorSequence = itemStates.Gradient
        }),
        Description = props.Description or itemStates.Description,
        Gradient = props.Gradient or itemStates.Gradient,

        PreviewContent = {
            props.PreviewContent,

            scope:Computed(function(use, scope: typeof(scope))
                if use(props.HidePreview) then
                    return
                end

                return scope:AssetIcon({
                    Size = scope:Lerp(UDim2.fromOffset(60, 60), UDim2.fromOffset(100, 100), intro),
                    AssetStates = itemStates,
                    Text = "",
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
            end)
        },

        -- Asset-specific tooltips can add their own lines from index 3.
        Labels = Utils.merge(props.Labels or {}, {
            [1] = {
                Text = scope:Computed(function(use, scope: typeof(scope))
                    if use(isUnobtainable) or use(isBattlepassExp) or not use(hasOwned) then
                        return
                    end

                    local owned = use(itemStates.OwnedAmount) or 0
                    local inventoryLimit = use(itemStates.InventoryLimit) or math.huge
                    if math.isfinite(inventoryLimit) then
                        return string.format(
                            "%sx / %sx Owned",
                            Utils.formatNumber(owned),
                            Utils.formatNumber(inventoryLimit)
                        )
                    end
                    return string.format("%sx Owned", Utils.formatNumber(owned))
                end)
            },
            [2] = {
                Text = scope:Computed(function(use, scope: typeof(scope))
                    if not use(isFoodItem) then
                        return
                    end

                    local exp = use(itemStates.Exp) or 0
                    return string.format("%sx Unit EXP", Utils.formatNumber(exp))
                end)
            }
        })
    }))
end
