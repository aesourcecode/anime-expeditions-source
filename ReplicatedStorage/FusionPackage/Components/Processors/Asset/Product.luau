local Package = script:FindFirstAncestor("FusionPackage")
local Players = game:GetService("Players")
local Nodes = require(game:GetService("ReplicatedStorage"):WaitForChild("Nodes"))

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Components = {
    ProductPrice = require(Package.Components.Processors.Asset.ProductPrice),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
}

export type Properties = AssetDataProcessor.Properties & {
    ProductId: Fusion.UsedAs<number?>,
    AssetStates: AssetDataProcessor.State?,
    Cost: Fusion.UsedAs<number>?,
    Upgrade: Fusion.UsedAs<number>?
}
local ModelTypes = {
    Unit = true,
    Skin = true,
    Emote = true,
    Mount = true,
    Accessory = true
}
local FeaturedAssets = {
    TraitReroll = true,
    VillainCurrency = true
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- AssetIcon tooltips pass AssetStates without Asset. Resolve the product key from
    -- those states first so GetProductDisplayInfo does not run against a nil key.
    local asset = scope:Fallback(
        props.Asset,
        props.AssetStates and scope:KeyOf(props.AssetStates, "Asset"),
        scope:Computed(function(use, scope: typeof(scope))
            local productId = use(props.ProductId)
            if productId then
                for product, productInfo in Dependencies.Information.Products.List do
                    if productInfo.ProductId == productId then
                        return product
                    end
                end
            end
        end)
    )
    local assetStates: AssetDataProcessor.State = props.AssetStates
        or scope:AssetDataProcessor(Utils.merge(props, { Asset = asset }))
    -- A reward's sheet flag can change without its containing product changing.
    local policyRevision = scope:Value(0)
    local policyConnection = Nodes.ASSET_INFO_LOADED:Connect(function(_, assetType, info)
        if assetType == "Product" or info.PaidRandomReward ~= nil then
            policyRevision:set(peek(policyRevision) + 1)
        end
    end)
    table.insert(scope, function()
        policyConnection:Disconnect()
    end)
    local policyResult = scope:ComputedAsync({}, function(use, scope: typeof(scope), token)
        local revision = use(policyRevision)
        local assetName = use(asset)
        local assetInfo = use(assetStates.Info)
        if not assetName then
            return {}
        end

        local offer, message = Dependencies.Information:GetProductOffer(Players.LocalPlayer, assetName)
        if token.cancelled then
            return {}
        end
        return {
            Revision = revision,
            Asset = assetName,
            Info = assetInfo,
            Allowed = offer ~= nil,
            Message = message,
            Offer = offer
        }
    end)
    local isPolicyLoading = scope:Computed(function(use)
        local result = use(policyResult)
        return result.Revision ~= use(policyRevision)
            or result.Asset ~= use(asset)
            or result.Info ~= use(assetStates.Info)
    end)
    local isPolicyEligible = scope:Computed(function(use)
        return not use(isPolicyLoading) and use(policyResult).Allowed == true
    end)
    local policyMessage = scope:Computed(function(use)
        if use(isPolicyLoading) then
            return "Checking availability..."
        end
        return use(policyResult).Message or "Unavailable"
    end)
    local policyLabel = scope:Computed(function(use)
        return if use(isPolicyLoading) then "Checking availability..." else "Unavailable"
    end)

    local displayInfo = scope:Computed(function(use)
        -- While policy is loading/refreshing, Offer may be nil; GetDisplayInfo then keeps
        -- sheet Rewards instead of wiping them to an empty "shown below" state.
        use(isPolicyLoading)
        local offer = use(policyResult).Offer
        return Dependencies.Information:GetProductDisplayInfo(use(asset), offer)
    end)
    local productId = scope:Fallback(props.ProductId, scope:KeyOf(assetStates.Info, "ProductId"))
    local giftingProductId = scope:Fallback(scope:KeyOf(assetStates.Info, "GiftingProductId"), productId)
    local productEffects = scope:KeyOf(assetStates.Info, "Effects")
    local originalPrice = scope:KeyOf(displayInfo, "OriginalPrice")

    -- Purchase Limits
    local isGamepass = scope:KeyOf(assetStates.Info, "IsGamepass")
    local purchaseLimit = scope:Switch(isGamepass)({
        Default = scope:KeyOf(assetStates.Info, "MaxPurchases"),
        [true] = 1
    })

    local resetKey = scope:KeyOf(assetStates.Info, "PurchaseResetKey")
    local productKey = scope:Computed(function(use)
        local asset = use(asset) or ""
        local resetKey = use(resetKey) or ""
        return asset .. resetKey
    end)

    local productData = scope:TKeyOf(Dependencies.PlayerData, { "Products", productKey })
    local purchaseCount = scope:TKeyOf(productData, { "Count" }, 0)
    local purchasesLeft = scope:Computed(function(use, scope: typeof(scope))
        local purchaseLimit = use(purchaseLimit)
        if purchaseLimit then
            local purchaseCount = use(purchaseCount) or 0
            return purchaseLimit - purchaseCount
        end
    end)
    local isPurchasable = scope:Computed(function(use, scope: typeof(scope))
        local purchaseCount = use(purchaseCount) or 0
        local purchaseLimit = use(purchaseLimit) or math.huge
        return purchaseCount < purchaseLimit
    end)
    local hasPurchased = scope:IsGreaterThan(purchaseCount, 0)
    local hasPurchaseLimit = scope:IsValid(purchaseLimit)

    -- Rewards
    local rewards = scope:Fallback(scope:KeyOf(displayInfo, "Rewards"), {})
    local rewardTypes = scope:ForPairs(
        rewards,
        function(use, scope: typeof(scope), index: number, rewardEntry: Types.RewardEntry)
            local reward = rewardEntry.Asset
            return index, Actions.GetAssetType(reward)
        end
    )

    local backgroundRewards = scope:Computed(function(use, scope: typeof(scope))
        local rewards = use(rewards) or {}
        local rewardTypes = use(rewardTypes) or {}
        local output = {}

        if type(rewards) == "table" then
            for index, rewardEntry: Types.RewardEntry in rewards do
                local rewardType = rewardTypes[index]
                if rewardType == "Item" then
                    table.insert(output, rewardEntry.Asset)
                end
            end
        end
        return output
    end)
    local modelRewards = scope:Computed(function(use, scope: typeof(scope))
        local rewards = use(rewards) or {}
        local rewardTypes = use(rewardTypes) or {}
        local output = {}

        if type(rewards) == "table" then
            for index, rewardEntry: Types.RewardEntry in rewards do
                local rewardType = rewardTypes[index]
                if ModelTypes[rewardType] then
                    table.insert(output, rewardEntry.Asset)
                end
            end
        end
        return output
    end)
    local featuredRewards = scope:Computed(function(use, scope: typeof(scope))
        local rewards = use(rewards) or {}
        local rewardTypes = use(rewardTypes) or {}
        local output = {}

        if type(rewards) == "table" then
            for index, rewardEntry: Types.RewardEntry in rewards do
                local rewardType = rewardTypes[index]
                if ModelTypes[rewardType] or FeaturedAssets[rewardEntry.Asset] then
                    table.insert(output, rewardEntry)
                end
            end
        end
        return output
    end)

    -- Other
    local tag = scope:KeyOf(assetStates.Info, "Tag")
    local information = scope:KeyOf(displayInfo, "Information")
    local hasTag = scope:IsValid(tag)
    local hasInformation = scope:IsValid(information)
    local productTypeEnum = scope:Switch(assetStates.SubType)({
        Gamepass = Enum.InfoType.GamePass
    })

    return Utils.merge(assetStates, {
        Info = displayInfo,
        Description = scope:KeyOf(displayInfo, "Description"),
        ProductId = productId,
        GiftProductId = giftingProductId,
        Price = scope:ProductPrice(productId, productTypeEnum),

        Rewards = rewards,
        BackgroundRewards = backgroundRewards,
        ModelRewards = modelRewards,
        FeaturedRewards = featuredRewards,
        RewardTypes = rewardTypes,
        OriginalPrice = originalPrice,
        PurchaseLimit = purchaseLimit,
        PurchaseCount = purchaseCount,
        PurchasesLeft = purchasesLeft,
        HasPurchased = hasPurchased,
        HasPurchaseLimit = hasPurchaseLimit,
        IsPurchasable = isPurchasable,
        IsGamepass = isGamepass,
        IsPolicyEligible = isPolicyEligible,
        IsPolicyLoading = isPolicyLoading,
        PolicyMessage = policyMessage,
        PolicyLabel = policyLabel,

        ShortDescription = scope:KeyOf(displayInfo, "ShortDescription"),
        Tag = tag,
        HasTag = hasTag,
        Information = information,
        HasInformation = hasInformation,
        Effects = productEffects,
        HasEffects = scope:IsFilled(productEffects),
        AssetGradient = scope:Fallback(assetStates.AssetGradient, Colors.Gradients.Exclusive)
    })
end

export type State = typeof(processor())
return processor
