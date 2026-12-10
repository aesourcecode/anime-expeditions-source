local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Block = require(Package.Components.Base.Block)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    Block = require(Package.Components.Base.Block),
    EmoteWheelPrompt = require(Package.Components.Prompts.EmoteWheel),
    MountWheelPrompt = require(Package.Components.Prompts.MountWheel),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    AssetSellRewards = require(Package.Components.Processors.Asset.AssetSellRewards),
    AssetFilter = require(Package.Components.Processors.Filters.Assets),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    FilterSelectionPrompt = require(Package.Components.Prompts.FilterSelection)
}

export type Properties = Block.Properties & {
    SellingIDs: Fusion.Value<{}>,
    AssetType: Fusion.UsedAs<string>?,
    IsSelling: Fusion.Value<boolean>?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 52),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalFlex = Enum.UIFlexAlignment.Fill,
    Padding = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:Computed(function(use, scope: typeof(scope))
        if not use(props.IsSelling) then
            return
        end

        -- States
        local sellCount = scope:Length(props.SellingIDs)
        local isSellDisabled = scope:IsEqual(sellCount, 0)

        local sellFilters = scope:Value({})
        local inventoryKey = scope:KeyOf(Dependencies.Information.AssetTypes, props.AssetType, "DataKey")
        local inventoryData = scope:KeyOf(Dependencies.PlayerData, inventoryKey)
        local filteredAssets = scope:AssetFilter({
            Assets = inventoryData,
            Filters = sellFilters
        })

        local suffix = scope:Switch(sellCount)({
            Default = "s",
            [1] = ""
        })
        local typeFormater =
            scope:Switch(props.AssetType)(Constants.Plural, scope:Output(string.format, "%s%%s", props.AssetType))
        local formattedType = scope:Output(string.format, typeFormater, suffix)

        local sellRewards = scope:ForPairs(props.SellingIDs, function(use, scope: typeof(scope), assetId: string)
            return assetId,
                scope:AssetSellRewards({
                    ID = assetId,
                    AssetType = props.AssetType
                })
        end)
        local mergedRewards = scope:Computed(function(use)
            local sellRewards = use(sellRewards) or {}
            local rewardEntries = {}

            for _, rewards in sellRewards do
                local rewards = use(rewards) or {}
                Utils.Table.MutExtend(rewardEntries, rewards)
            end
            return Dependencies.Information:MergeRewardEntries(rewardEntries)
        end)

        -- Functions
        local function promptSellConfirmation()
            local sellCount = peek(sellCount)
            local assetIds = peek(props.SellingIDs)
            local assetType = peek(props.AssetType)
            local formattedType = peek(formattedType)
            local lowerType = string.lower(assetType)

            scope:ConfirmationPrompt({
                Title = "Sell Confirmation",
                Text = `Are you sure you would like to sell these {sellCount} {lowerType}?`,
                SubText = Utils.transparency(
                    Utils.color(`Sold {lowerType} will be PERMANENTLY deleted!`, Colors.Red),
                    0
                ),
                Assets = peek(mergedRewards),
                DeclineText = `Sell {sellCount} {formattedType}`,
                Icon = Images.Icons_26px.Trash,
                StackOrder = 2,

                OnDecline = function()
                    Actions.SellAssets(assetType, assetIds)
                    props.SellingIDs:set({})
                    props.IsSelling:set(false)
                end,
                OnCancel = function() end
            })
        end

        local function selectFiltered()
            local sellFilters = peek(sellFilters)
            if next(sellFilters) then
                local gridAssetIds = Actions[`GetAssetIDs{props.SellingIDs}`]()
                local filteredAssets = peek(filteredAssets)
                local inventoryData = peek(inventoryData)
                local sellingIds = peek(props.SellingIDs)

                for _, assetId in gridAssetIds do
                    local assetData = inventoryData[assetId] or {}
                    if not Dependencies.Information:CanSellAsset(assetData) then
                        continue
                    end

                    sellingIds[assetId] = filteredAssets[assetId] or nil
                end
                props.SellingIDs:set(sellingIds)
            else
                props.SellingIDs:set({})
            end
        end

        local function promptQuickSelection()
            scope:FilterSelectionPrompt({
                Title = "Select by Filter",
                Filters = sellFilters,
                FilterType = props.AssetType,
                Gradient = Colors.Gradients.Blue,

                OnConfirm = function(filters: {})
                    print(filters)
                    sellFilters:set(filters)
                    selectFiltered()
                end
            })
        end

        return scope:Block(Utils.merge(props, {
            [Children] = {
                Sell = scope:PrimaryButton({
                    Size = UDim2.fromScale(1, 1),
                    Text = scope:Output(string.format, "Sell %i %s", sellCount, formattedType),
                    TextSize = 22,
                    Gradient = Colors.Gradients.Red,
                    Disabled = isSellDisabled,

                    [OnEvent("Activated")] = promptSellConfirmation
                }),
                QuickSelect = scope:PrimaryButton({
                    Size = UDim2.fromScale(1, 1),
                    Text = "Select by Filter",
                    TextSize = 22,
                    Gradient = Colors.Gradients.Blue,

                    [OnEvent("Activated")] = promptQuickSelection
                }),
                Stop = scope:PrimaryButton({
                    Size = UDim2.fromScale(1, 1),
                    Text = "Stop Selling",
                    TextSize = 22,
                    Gradient = Colors.Gradients.Grey,
                    LayoutOrder = 20,

                    [OnEvent("Activated")] = function()
                        props.IsSelling:set(false)
                        props.SellingIDs:set({})
                    end
                })
            }
        }))
    end)
end
