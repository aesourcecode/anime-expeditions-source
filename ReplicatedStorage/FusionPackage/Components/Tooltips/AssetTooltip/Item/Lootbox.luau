local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local BaseTooltip = require(Package.Components.Tooltips.Base)
local ItemProcessor = require(Package.Components.Processors.Asset.Item)
local Components = {
    LootboxRewardsProcessor = require(Package.Components.Processors.LootboxRewards),
    BaseTooltip = require(Package.Components.Tooltips.Base),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

export type Properties = BaseTooltip.Properties & {
    ItemStates: ItemProcessor.State?,
    AssetStates: AssetDataProcessor.State?,
    Asset: Fusion.UsedAs<string>,
    Data: Fusion.UsedAs<{}>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local itemStates: ItemProcessor.State = props.ItemStates or scope:ItemProcessor(props)
    local pityData = scope:TKeyOf(Dependencies.PlayerData, { "LootboxData", itemStates.Asset, "Pity" })
    local hasOwned = scope:IsValid(itemStates.OwnedAmount, "number")
    local _hasExp = scope:IsValid(itemStates.Exp)

    local isChanceHidden = scope:KeyOf(itemStates.Info, "ChancesHidden")
    local isUnobtainable = scope:KeyOf(itemStates.Info, "Unobtainable")
    local rewards = scope:LootboxRewardsProcessor({
        Asset = itemStates.Asset,
        Rewards = scope:KeyOf(itemStates.Info, "Rewards")
    })

    -- Styling
    local intro = scope:Intro(12)
    local gradient = scope:Switch(itemStates.AssetGradient)({
        Default = itemStates.AssetGradient,
        [Colors.Gradients.SolidWhite] = itemStates.Gradient
    })

    return scope:BaseTooltip(Utils.merge(props, {
        Size = UDim2.fromOffset(560, 0),
        Title = itemStates.Name,
        Subtitle = itemStates.DisplaySubType,
        SubtitleGradient = scope:ScrollingGradient({
            ColorSequence = gradient
        }),
        Description = itemStates.Description,
        Gradient = gradient,

        PreviewContent = scope:AssetIcon({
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
        }),
        Content = {
            scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = "Possible Rewards:",
                TextGradient = scope:ScrollingGradient({
                    ColorSequence = gradient
                }),
                GradientRotation = 0,
                TextSize = 18,
                TextXAlignment = Enum.TextXAlignment.Left,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                LayoutOrder = 50
            }),
            Rewards = scope:ThemedBlock({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 8),
                Wraps = true,
                Theme = "Outlined",
                Gradient = gradient,
                LayoutOrder = 60,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    scope:ForPairs(scope:StableKeys(rewards), function(use, scope: typeof(scope), index: number)
                        local rewardEntry = scope:KeyOf(rewards, index)

                        return index,
                            scope:RewardSlot({
                                Size = UDim2.fromOffset(80, 80),
                                RewardEntry = rewardEntry,
                                PityData = pityData,
                                HideChance = isChanceHidden,
                                LayoutOrder = index
                            })
                    end)
                }
            })
        },

        Labels = {
            [1] = {
                Text = scope:Computed(function(use, scope: typeof(scope))
                    if use(isUnobtainable) or not use(hasOwned) then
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
            }
        }
    }))
end
