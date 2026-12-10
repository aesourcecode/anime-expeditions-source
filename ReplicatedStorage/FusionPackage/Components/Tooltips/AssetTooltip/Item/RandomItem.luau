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
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    Block = require(Package.Components.Base.Block),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

type Properties = BaseTooltip.Properties & {
    ItemStates: ItemProcessor.State?,
    AssetStates: AssetDataProcessor.State?,
    Asset: Fusion.UsedAs<string>,
    Data: Fusion.UsedAs<{}>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local itemStates: ItemProcessor.State = props.ItemStates or scope:ItemProcessor(props)
    local entries = scope:KeyOf(itemStates.Data, "Entries")

    return scope:BaseTooltip(Utils.merge(
        props,
        {
            Title = "Random AFK Reward",
            Subtitle = "Possible Rewards",
            Gradient = itemStates.Gradient,
            SubtitleGradient = itemStates.Gradient,
            Description = "Pre-Release Event Exclusive!\nGain one of the following rewards:",

            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                LayoutOrder = 10,

                [Children] = scope:ForPairs(
                    scope:StableKeys(entries),
                    function(use, scope: typeof(scope), index: number)
                        local entry = scope:KeyOf(entries, index)
                        local asset = scope:KeyOf(entry, "Asset")
                        local entryStates = scope:AssetDataProcessor({ Asset = asset })

                        return index,
                            scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 8),
                                LayoutOrder = index,

                                [Children] = {
                                    scope:AssetIcon({
                                        Size = UDim2.fromOffset(48, 48),
                                        Asset = asset,
                                        Shining = true,
                                        HasTooltip = false
                                    }),
                                    scope:ThemedBlock({
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Theme = "FutureGray",
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,

                                        Content = {
                                            scope:New "UIPadding" {
                                                PaddingTop = UDim.new(0, 8),
                                                PaddingBottom = UDim.new(0, 8),
                                                PaddingLeft = UDim.new(0, 12),
                                                PaddingRight = UDim.new(0, 12)
                                            },
                                            scope:StyledTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = scope:Computed(function(use, scope: typeof(scope))
                                                    return use(entryStates.Name) or use(asset)
                                                end),
                                                TextSize = 18,
                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                                LayoutOrder = 10
                                            })
                                        },
                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    })
                                }
                            })
                    end
                )
            })
        } :: Properties
    ))
end
