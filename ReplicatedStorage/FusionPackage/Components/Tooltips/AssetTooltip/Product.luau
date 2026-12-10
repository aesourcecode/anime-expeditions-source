local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local BaseTooltip = require(Package.Components.Tooltips.Base)
local ProductProcessor = require(Package.Components.Processors.Asset.Product)
local Components = {
    BaseTooltip = require(Package.Components.Tooltips.Base),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ProductProcessor = require(Package.Components.Processors.Asset.Product),
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

export type Properties = BaseTooltip.Properties & {
    ProductStates: ProductProcessor.State?,
    AssetStates: AssetDataProcessor.State?,
    Asset: Fusion.UsedAs<string>,
    Data: Fusion.UsedAs<{}>?,
    HidePreview: Fusion.UsedAs<boolean>?,
    HidePurchase: Fusion.UsedAs<boolean>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local productStates: ProductProcessor.State = props.ProductStates or scope:ProductProcessor(props)
    local rewards = scope:Fallback(productStates.Rewards, scope:KeyOf(productStates.Info, "Rewards"), {})

    local rewardCount = scope:Length(rewards)
    local hasRewards = scope:IsGreaterThan(rewardCount, 0)
    local isPreviewIconEnabled = scope:Not(hasRewards)
    local isRewardTooltipEnabled = scope:IsLessThan(rewardCount, 2)

    -- Styling
    local intro = scope:Intro(12)
    local gradient = productStates.AssetGradient

    return scope:BaseTooltip(Utils.merge(props, {
        Size = UDim2.fromOffset(560, 0),
        Title = productStates.Name,
        Subtitle = scope:Output(string.format, "Purchasable %s", productStates.DisplaySubType),
        SubtitleGradient = scope:ScrollingGradient({
            ColorSequence = gradient
        }),
        Description = productStates.Description,
        Gradient = gradient,

        PreviewContent = scope:Computed(function(use, scope: typeof(scope))
            if use(props.HidePreview) or not use(isPreviewIconEnabled) then
                return
            end

            return scope:AssetIcon({
                Size = scope:Lerp(UDim2.fromOffset(60, 60), UDim2.fromOffset(100, 100), intro),
                AssetStates = productStates,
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
        end),
        Content = {
            Rewards = scope:Computed(function(use, scope: typeof(scope))
                if not use(hasRewards) then
                    return
                end

                return {
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = "Rewards:",
                        TextGradient = scope:ScrollingGradient({
                            ColorSequence = gradient
                        }),
                        GradientRotation = 0,
                        TextSize = 18,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        LayoutOrder = 50
                    }),
                    Slots = scope:ThemedBlock({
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
                            scope:ForPairs(
                                scope:StableKeys(rewards),
                                function(use, scope: typeof(scope), index: number)
                                    local rewardEntry = scope:KeyOf(rewards, index)
                                    local rewardAsset = scope:KeyOf(rewardEntry, "Asset")

                                    return index,
                                        scope:Block({
                                            Size = scope:Switch(isRewardTooltipEnabled)({
                                                Default = UDim2.new(),
                                                [true] = UDim2.fromScale(1, 0)
                                            }),
                                            AutomaticSize = scope:Switch(isRewardTooltipEnabled)({
                                                Default = Enum.AutomaticSize.XY,
                                                [true] = Enum.AutomaticSize.Y
                                            }),
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            Padding = UDim.new(0, 12),
                                            Interactable = false,
                                            LayoutOrder = index,

                                            [Children] = {
                                                scope:RewardSlot({
                                                    Size = UDim2.fromOffset(100, 100),
                                                    RewardEntry = rewardEntry,
                                                    BypassesLimit = true
                                                }),
                                                Info = scope:Computed(function(use, scope: typeof(scope))
                                                    if not use(isRewardTooltipEnabled) then
                                                        return
                                                    end

                                                    return scope:AssetTooltip({
                                                        Size = UDim2.fromScale(1, 0),
                                                        Asset = rewardAsset,
                                                        HidePreview = true,
                                                        UIScale = 1,
                                                        LayoutOrder = 10,

                                                        [Children] = scope:New "UIFlexItem" {
                                                            FlexMode = Enum.UIFlexMode.Fill
                                                        }
                                                    })
                                                end)
                                            }
                                        })
                                end
                            )
                        }
                    })
                }
            end)
        },

        Labels = {
            [1] = {
                Text = scope:Computed(function(use, scope: typeof(scope))
                    if use(productStates.SubType) ~= "Gamepass" then
                        return
                    end

                    local hasPurchased = use(productStates.HasPurchased)
                    if hasPurchased then
                        return "Gamepass Activated!"
                    end
                end)
            },
            [2] = {
                Text = scope:Computed(function(use, scope: typeof(scope))
                    if use(productStates.SubType) == "Gamepass" then
                        return
                    end

                    local purchaseCount = use(productStates.PurchaseCount) or 0
                    if purchaseCount > 0 then
                        local formattedCount = Utils.formatNumber(purchaseCount)
                        return `{formattedCount}x Purchased`
                    end
                end)
            }
        }
    }))
end
